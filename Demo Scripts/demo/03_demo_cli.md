# CLI Demo Script (Cortex Code Terminal)
## CoCo Interface: Cortex Code CLI
## Persona: Data Engineer / Pipeline Builder

---

## Pre-Demo Setup

1. Open terminal with Cortex Code CLI active
2. Ensure connection is set to `badams` (or your demo connection)
3. Have `SKI_RESORT` database accessible
4. Optionally: have this file open in a split pane for reference

---

## Demo Flow (5 beats, ~10 minutes)

### Beat 1: Schema Exploration — "Understand the Data"

**Prompt to CoCo CLI:**
> What tables are in the SKI_RESORT database? Give me an overview of the data model — how do the RAW, STAGING, MARTS, and SEMANTIC schemas relate?

**What happens:**
- CoCo explores the schemas, lists tables with row counts
- Explains the medallion architecture (RAW → STAGING → MARTS → SEMANTIC)
- Shows the 21 MARTS tables + 11 semantic views

**Talking Point:**
> "First day on a new project. Instead of reading a wiki that's 6 months out of date, the engineer asks CoCo to map the data estate. Complete schema understanding in 30 seconds."

---

### Beat 2: Build a Pipeline — "Create a Dynamic Table"

**Prompt to CoCo CLI:**
> I need a dynamic table that shows hourly lift utilization rates. Compare the actual scan counts from FACT_LIFT_SCANS against the rated capacity from DIM_LIFT. Flag hours where we exceed 95% capacity. Put it in the MARTS schema.

**What happens:**
- CoCo generates the CREATE DYNAMIC TABLE DDL
- Joins FACT_LIFT_SCANS with DIM_LIFT
- Calculates utilization percentage
- Adds capacity_exceeded boolean flag
- Executes it (DT_LIFT_UTILIZATION already exists — show the generation)

**Talking Point:**
> "From English description to deployed pipeline in one prompt. No dbt YAML. No Airflow DAG. No PR review cycle. The DT auto-refreshes on its own schedule."

**Follow-up prompt:**
> Show me the busiest lifts by average utilization. Which ones are consistently over capacity?

---

### Beat 3: AI Functions Inline — "Analyze Unstructured Data"

**Prompt to CoCo CLI:**
> Run sentiment analysis on the social media tweets in SKI_RESORT.RAW.SOCIAL_MEDIA_TWEETS. Then for the negative ones, use AI_COMPLETE to extract the department responsible and suggested action as JSON.

**What happens:**
- CoCo writes and executes the AI_SENTIMENT query
- Shows sentiment scores alongside labeled sentiment
- Runs AI_COMPLETE on negative tweets → structured JSON output

**Talking Point:**
> "AI functions are just SQL. No Python notebook. No ML infrastructure. The data engineer adds intelligence to the pipeline with one function call."

---

### Beat 4: Lineage — "Trace the Data"

**Prompt to CoCo CLI:**
> Show me the lineage for SKI_RESORT.MARTS.FACT_LIFT_SCANS — what are its upstream sources?

**What CoCo does:**
- Runs `cortex lineage SKI_RESORT.MARTS.FACT_LIFT_SCANS --direction upstream --tree`
- Shows the provenance chain from RAW → STAGING → MARTS

**Alternative (run manually):**
```bash
cortex lineage SKI_RESORT.MARTS.FACT_LIFT_SCANS --direction upstream --tree
```

**Talking Point:**
> "Before refactoring a pipeline, you need to know what depends on what. Lineage is built into the platform — no separate cataloging tool needed."

---

### Beat 5: Semantic View Creation — "Ship a Data Product"

**Prompt to CoCo CLI:**
> Create a semantic view for the DT_LIFT_UTILIZATION dynamic table I just built. Include metrics for average utilization, hours over capacity, and average wait time. Dimensions should be lift name, terrain type, day of week, and is_weekend.

**What happens:**
- CoCo generates a CREATE SEMANTIC VIEW statement
- Includes proper metric expressions (SUM, AVG, COUNT)
- Adds dimension definitions with comments
- Shows how this becomes queryable via Cortex Analyst

**Talking Point:**
> "The engineer just built a pipeline AND a semantic layer in under 2 minutes. That semantic view is now instantly available in CoWork for the GM to query in natural language. Full loop: engineer builds → semantic view → executive queries."

---

## Transition to Desktop

> "The CLI is the engineer's power tool. But what about the analyst who lives in data all day — investigating anomalies, building complex multi-table analyses, iterating on queries? That's where Desktop shines..."

---

## Fallback Prompts

- "Describe the columns in SKI_RESORT.MARTS.FACT_TICKET_SALES"
- "Write a query showing revenue by customer segment for the 2024-2025 season"
- "What semantic views exist in SKI_RESORT? Describe SEM_REVENUE"
- "Create an alert that fires when any lift exceeds 95% capacity for 3 consecutive hours"
