# Breakfast and Build with Cortex Code

Demo repo for the LA "Breakfast and Build" event — a hands-on showcase of
[Snowflake Cortex Code](https://docs.snowflake.com/en/user-guide/cortex-code/cortex-code)
across all three of its interfaces: CoWork (Snowsight), CLI (terminal), and
Desktop app. The story runs through a fictional ski resort on a powder day.

> **Demo only.** See [DISCLAIMER.md](DISCLAIMER.md) before using this repo.

---

## What This Showcases

One governed dataset. Three personas. Three interfaces. One continuous story.

| Act | Interface | Persona | Duration |
|-----|-----------|---------|----------|
| 1 | CoWork (Snowsight) | Resort GM / Executive | ~8 min |
| 2 | CLI (Terminal) | Data Engineer | ~10 min |
| 3 | Desktop App | Data Analyst | ~10 min |

**Cortex features demonstrated:**
- Cortex Agent with 14 tools (11 semantic views + Cortex Search + code execution + charting)
- Cortex Analyst (text-to-SQL via semantic views)
- Cortex Search (unstructured policy/FAQ retrieval)
- Inline AI functions: `SENTIMENT`, `COMPLETE`, `CLASSIFY_TEXT`
- Dynamic Tables (real-time lift utilization)
- dbt + `dbt_semantic_view` materialization for governed semantic layer

---

## Repo Map

| Path | What it is |
|------|-----------|
| `01_cortex_agent.sql` | `CREATE AGENT` DDL — 14 tools wired to the ski resort data |
| `02_demo_cowork.md` | Act 1 prompt script — CoWork / Snowsight (GM persona) |
| `03_demo_cli.md` | Act 2 prompt script — Cortex Code CLI (Data Engineer persona) |
| `04_demo_desktop.md` | Act 3 prompt script — Desktop app (Data Analyst persona) |
| `05_demo_master_flow.md` | Full presenter guide with pre-demo checklist and transitions |
| `06_ai_vignettes.sql` | Standalone SQL demos: sentiment, classification, completion |
| `07_lift_utilization_dt.sql` | Dynamic Table DDL — real-time lift capacity monitoring |
| `data-generation/` | Python scripts that generate all synthetic RAW data |
| `dbt_ski_resort/` | dbt project: staging → dimensions → facts → semantic views |
| `Demo Scripts/CoCo_Demo/` | Alternate 20-min demo flow + Streamlit backup app |

---

## Recreating the Setup

### Prerequisites

- Snowflake account with Cortex features enabled
- Python 3.9+, dbt-snowflake, and pre-commit installed
- A `connections.toml` entry (or equivalent) with your account, role, and warehouse

### Step 1 — Generate raw data

```bash
cd data-generation
pip install -r requirements.txt        # if requirements.txt exists, else: pip install snowflake-connector-python pandas faker
python generate_complete_ski_data.py   # ~12.5M rows across 27 tables
python generate_documents.py           # policy/FAQ docs for Cortex Search
python load_documents_to_snowflake.py  # uploads docs to stage
```

### Step 2 — Build the dimensional model

```bash
cd dbt_ski_resort
dbt deps --profiles-dir .
dbt seed --profiles-dir .
dbt run --profiles-dir .
```

This builds: `STAGING` views → `MARTS` dimensions + facts → `SEMANTIC` semantic views.

### Step 3 — Create the Cortex Agent

Run `01_cortex_agent.sql` in Snowsight or via `snow sql`. This creates
`SKI_RESORT.SEMANTIC.SKI_RESORT_AGENT` with all 14 tools attached.

Verify:
```sql
SHOW AGENTS IN SCHEMA SKI_RESORT.SEMANTIC;
SHOW CORTEX SEARCH SERVICES IN DATABASE SKI_RESORT;
SELECT COUNT(*) FROM SKI_RESORT.MARTS.DT_LIFT_UTILIZATION;
```

---

## Database Architecture

```
SKI_RESORT (Database)
├── RAW      — 27 tables: synthetic operational data (5 ski seasons, 8K customers, 12.5M+ rows)
├── STAGING  — 25 views: type-cast, deduped, business logic
├── MARTS    — 21 tables: 6 Kimball dimensions + 15 incremental fact tables
└── SEMANTIC — 11 semantic views (Cortex Analyst) + 1 Cortex Search service
```

### Semantic Views (Cortex Analyst)

| View | Coverage |
|------|---------|
| `SEM_DAILY_SUMMARY` | Executive KPIs |
| `SEM_REVENUE` | Ticket, rental, F&B performance |
| `SEM_CUSTOMER_BEHAVIOR` | Visit cadence and persona analysis |
| `SEM_OPERATIONS` | Lift usage, maintenance, grooming |
| `SEM_WEATHER_ANALYTICS` | Conditions and attendance impact |
| `SEM_STAFFING_ANALYTICS` | Labor management |
| `SEM_MARKETING_ANALYTICS` | Campaign ROI |
| `SEM_CUSTOMER_SATISFACTION` | Feedback analysis |
| `SEM_SAFETY_INCIDENTS` | Incident tracking |
| `SEM_LESSONS_ANALYTICS` | Ski school metrics |
| `SEM_PASSHOLDER_ANALYTICS` | Pass utilization and retention |

---

## Connection Details (Demo Account)

The scripts in this repo target a specific internal Snowflake demo account.
Substitute your own values if recreating:

| Setting | Demo Value |
|---------|-----------|
| Account | `SFSENORTHAMERICA-BADAMS_AWS` |
| Role | `DATA_ENGINEER` |
| Warehouse | `ADHOC_WH` |
| Database | `SKI_RESORT` |

---

## Source

Adapted from [Jeremy-Demlow/AgentMangement](https://github.com/Jeremy-Demlow/AgentMangement).
