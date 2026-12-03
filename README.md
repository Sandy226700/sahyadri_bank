# Sahyadri Digital Bank (SDB) — Multi-Format Banking ETL Pipeline, REST API & Role-Separated Mobile Portal

An end-to-end financial data engineering and core banking operations platform that ingests heterogeneous transaction feeds (`CSV`, `JSON`, `PDF`, `TXT`, `XLSX`), enforces automated Data Quality (`R0–R6`) and AML compliance rules (`A1–A2`), tracks batch execution telemetry (`pipeline_execution_logs`), and serves a decoupled **FastAPI + MySQL** backend to a role-separated **Flutter (SDB)** mobile client.

---

## System Architecture

```text
┌─────────────────────────────────────────────────────────────────────────┐
│                    1. MULTI-FORMAT INGESTION (Python ETL)               │
│   CSV  │  JSON  │  PDF (Control Totals)  │  TXT (Pipe/Fixed)  │  XLSX   │
└────────────────────────────────────┬────────────────────────────────────┘
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│               2. STAGING, DQ & AML ENGINE (MySQL Warehouse)             │
│  • Staging Tables (stg_*) & File Lineage (ingestion_audit)              │
│  • Batch Run Telemetry (pipeline_execution_logs: SUCCESS/PARTIAL/FAILED)│
│  • Automated Data Quality Rules (R0–R6 → dq_results)                    │
│  • AML / Velocity Monitoring Rules (A1–A2 → alerts)                     │
│  • Deduplicated Ledger (transactions_hist) & Analytical Views           │
└────────────────────────────────────┬────────────────────────────────────┘
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                    3. REST API GATEWAY (FastAPI / Render)               │
│  /health │ /accounts │ /transactions │ /branches │ /executions          │
│  /audit  │ /dq       │ /alerts       │ /history                         │
└────────────────────────────────────┬────────────────────────────────────┘
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│             4. ROLE-SEPARATED MOBILE CLIENT (Flutter — SDB)             │
│  • Banker Portal: Cities → Branches → Customers → Ledger & e-Statement  │
│  • Developer Ops Console: Warehouse KPIs, Execution Runs, DQ & Audits   │
└─────────────────────────────────────────────────────────────────────────┘