import os
from typing import Optional
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from db import connect

app = FastAPI(title="Sahyadri Digital Bank API", version="2.2.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


def fetch_all(query: str, params: tuple = ()):
    conn = connect()
    try:
        with conn.cursor() as cur:
            cur.execute(query, params)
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
    query = """
        SELECT
            a.*,
            COALESCE(b.primary_branch_id, ((a.account_id - 1) % 7) + 1) AS branch_id
        FROM v_account_summary a
        LEFT JOIN (
            SELECT account_id, MIN(branch_id) AS primary_branch_id
            FROM transactions_hist
            GROUP BY account_id
        ) b ON a.account_id = b.account_id
    """
    try:
        rows = fetch_all(query)
    except Exception:
        rows = fetch_all("SELECT * FROM v_account_summary")
    return sort_by_first_available(rows, ["account_id"], reverse=False)


@app.get("/transactions")
def get_transactions(account_id: Optional[int] = Query(default=None)):
    if account_id is not None:
        try:
            return fetch_all(
                """
                SELECT * FROM transactions_hist
                WHERE account_id = %s
                ORDER BY transaction_date DESC, last_updated_ts DESC
                """,
                (account_id,),
            )
        except Exception:
            return fetch_all(
                "SELECT * FROM v_all_transactions WHERE account_id = %s",
                (account_id,),
            )

    try:
        rows = fetch_all(
            "SELECT * FROM transactions_hist ORDER BY transaction_date DESC, last_updated_ts DESC LIMIT 500"
        )
    except Exception:
        rows = fetch_all("SELECT * FROM v_all_transactions LIMIT 500")
    return sort_by_first_available(
        rows, ["transaction_date", "txn_date", "transaction_id"], reverse=True
    )


@app.get("/branches")
@app.get("/branch-summary")
def get_branches():
    rows = fetch_all("SELECT * FROM v_branch_daily_summary")
    return sort_by_first_available(
        rows, ["transaction_date", "txn_date", "branch_id"], reverse=True
    )


@app.get("/executions")
@app.get("/pipeline-logs")
def get_pipeline_executions():
    try:
        return fetch_all(
            """
            SELECT
                execution_id,
                start_time,
                end_time,
                TIMESTAMPDIFF(SECOND, start_time, COALESCE(end_time, NOW())) AS duration_sec,
                total_records,
                success_records,
                failed_records,
                execution_status,
                triggered_by,
                error_summary
            FROM pipeline_execution_logs
            ORDER BY start_time DESC
            LIMIT 50
            """
        )
    except Exception:
        return []


@app.get("/audit")
@app.get("/audit-logs")
def get_audit():
    rows = fetch_all("SELECT * FROM ingestion_audit")
    return sort_by_first_available(
        rows, ["audit_id", "run_id", "run_ts"], reverse=True
    )[:50]


@app.get("/dq")
def get_dq_results():
    return fetch_all("SELECT * FROM dq_results ORDER BY result_id DESC LIMIT 50")


@app.get("/alerts")
def get_alerts():
    return fetch_all("SELECT * FROM alerts ORDER BY alert_id DESC LIMIT 100")


@app.get("/history")
def get_history_summary():
    return fetch_all(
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