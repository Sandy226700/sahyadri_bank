import uuid
from datetime import datetime
from typing import Optional
from db import connect


def start_pipeline_execution(triggered_by: str = "LOCAL_BATCH") -> str:
    """Inserts a RUNNING execution row and returns its unique execution_id."""
    execution_id = (
        f"EXEC-{datetime.now().strftime('%Y%m%d-%H%M%S')}-{uuid.uuid4().hex[:6].upper()}"
    )
    conn = connect()
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                INSERT INTO pipeline_execution_logs
                    (execution_id, start_time, execution_status, triggered_by)
                VALUES (%s, %s, 'RUNNING', %s)
                """,
                (execution_id, datetime.now(), triggered_by),
            )
        conn.commit()
        return execution_id
    finally:
        conn.close()


def finish_pipeline_execution(
    execution_id: str,
    total_records: int,
    success_records: int,
    failed_records: int,
    error_summary: Optional[str] = None,
) -> str:
    """Finalizes the execution log with record metrics and computed status."""
    if error_summary and success_records == 0:
        status = "FAILED"
    elif failed_records > 0 or error_summary:
        status = "PARTIAL"
    else:
        status = "SUCCESS"

    conn = connect()
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                UPDATE pipeline_execution_logs
                SET end_time = %s,
                    total_records = %s,
                    success_records = %s,
                    failed_records = %s,
                    execution_status = %s,
                    error_summary = %s
                WHERE execution_id = %s
                """,
                (
                    datetime.now(),
                    int(total_records),
                    int(success_records),
                    int(failed_records),
                    status,
                    error_summary,
                    execution_id,
                ),
            )
        conn.commit()
        return status
    finally:
        conn.close()


# Example integration inside your main ETL runner:
if __name__ == "__main__":
    exec_id = start_pipeline_execution(triggered_by="sandy226700")
    total_rec = 0
    success_rec = 0
    failed_rec = 0

    try:
        # Replace these placeholders with your actual loader / DQ return counts:
        # total_rec, success_rec, failed_rec = run_all_ingestors_and_dq()
        total_rec, success_rec, failed_rec = 120, 118, 2
        final_status = finish_pipeline_execution(
            exec_id, total_rec, success_rec, failed_rec
        )
        print(f"Pipeline {exec_id} completed with status: {final_status}")
    except Exception as exc:
        finish_pipeline_execution(
            exec_id, total_rec, success_rec, failed_rec, error_summary=str(exc)
        )
        raise