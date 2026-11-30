import os
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from db import connect

app = FastAPI(title="Sahyadri Digital Bank API", version="2.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


def fetch_all(query: str):
    conn = connect()
    try:
        with conn.cursor() as cur:
            cur.execute(query)
            columns = [desc[0] for desc in cur.description] if cur.description else []
            rows = cur.fetchall()
            return [dict(zip(columns, row)) for row in rows]
    except Exception as exc:
        raise HTTPException(status_code=500, detail=str(exc))
    finally:
        conn.close()


def sort_by_first_available(
    rows: list[dict], candidate_keys: list[str], reverse: bool = True
):
    if not rows:
        return rows
    for key in candidate_keys:
        if key in rows[0]:
            return sorted(rows, key=lambda r: str(r.get(key) or ""), reverse=reverse)
    return rows


@app.get("/health")
def health_check():
    fetch_all("SELECT 1 AS ok")
    return {
        "status": "healthy",
        "environment": os.getenv("APP_ENV", "dev").strip().upper(),
    }


@app.get("/accounts")
def get_accounts():
    rows = fetch_all("SELECT * FROM v_account_summary")
    return sort_by_first_available(rows, ["account_id"], reverse=False)


@app.get("/transactions")
def get_transactions():
    try:
        rows = fetch_all(
            "SELECT * FROM transactions_hist ORDER BY transaction_date DESC, last_updated_ts DESC LIMIT 200"
        )
    except Exception:
        rows = fetch_all("SELECT * FROM v_all_transactions LIMIT 200")
    return sort_by_first_available(
        rows, ["transaction_date", "txn_date", "transaction_id"], reverse=True
    )[:120]


@app.get("/branches")
@app.get("/branch-summary")
def get_branches():
    rows = fetch_all("SELECT * FROM v_branch_daily_summary")
    return sort_by_first_available(
        rows, ["transaction_date", "txn_date", "branch_id"], reverse=True
    )


@app.get("/audit")
@app.get("/audit-logs")
def get_audit():
    rows = fetch_all("SELECT * FROM ingestion_audit")
    return sort_by_first_available(
        rows, ["audit_id", "run_id", "run_ts"], reverse=True
    )[:50]


@app.get("/dq")
def get_dq_results():
    rows = fetch_all("SELECT * FROM dq_results ORDER BY result_id DESC LIMIT 50")
    return rows


@app.get("/alerts")
def get_alerts():
    rows = fetch_all("SELECT * FROM alerts ORDER BY alert_id DESC LIMIT 100")
    return rows


@app.get("/history")
def get_history_summary():
    rows = fetch_all(
        """
        SELECT
            COUNT(*) AS total_records,
            COUNT(DISTINCT account_id) AS active_accounts,
            COUNT(DISTINCT branch_id) AS active_branches,
            ROUND(SUM(amount), 2) AS gross_volume,
            MIN(transaction_date) AS earliest_date,
            MAX(transaction_date) AS latest_date,
            MAX(last_updated_ts) AS last_warehouse_sync
        FROM transactions_hist
        """
    )
    return rows