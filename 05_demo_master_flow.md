# Master Presenter Guide: CoCo Cross-Interface Demo
## "Peak Day Operations" — One Platform, Three Interfaces

---

## Demo Overview

| Item | Details |
|------|---------|
| **Duration** | 25-30 minutes total (8 + 10 + 10 + 2 wrap) |
| **Database** | `SKI_RESORT` on `SFSENORTHAMERICA-BADAMS_AWS` |
| **Agent** | `SKI_RESORT.SEMANTIC.SKI_RESORT_AGENT` |
| **Warehouse** | `ADHOC_WH` |
| **Key Objects** | 11 semantic views, 1 Cortex Search, 1 Cortex Agent, 1 Dynamic Table |

---

## Narrative Arc

> A big powder day just hit Alpine Peaks Resort. The GM needs to understand capacity, revenue impact, and guest satisfaction. Each CoCo interface serves a different persona in that story.

| Act | Interface | Persona | Duration |
|-----|-----------|---------|----------|
| 1 | CoWork (Snowsight) | Resort GM / Executive | ~8 min |
| 2 | CLI (Terminal) | Data Engineer | ~10 min |
| 3 | Desktop App | Data Analyst | ~10 min |
| Wrap | All | — | ~2 min |

---

## Pre-Demo Checklist (DO THIS 10 MINUTES BEFORE)

- [ ] **Warm up semantic views** — Run one query against each:
  ```sql
  SELECT 1 FROM SEMANTIC_VIEW(SKI_RESORT.SEMANTIC.SEM_REVENUE METRICS ticket_revenue) LIMIT 1;
  SELECT 1 FROM SEMANTIC_VIEW(SKI_RESORT.SEMANTIC.SEM_DAILY_SUMMARY METRICS total_visits) LIMIT 1;
  ```
- [ ] **Verify agent exists:**
  ```sql
  SHOW AGENTS IN SCHEMA SKI_RESORT.SEMANTIC;
  ```
- [ ] **Verify DT is refreshed:**
  ```sql
  SELECT COUNT(*) FROM SKI_RESORT.MARTS.DT_LIFT_UTILIZATION;
  ```
- [ ] **Verify Cortex Search is active:**
  ```sql
  SHOW CORTEX SEARCH SERVICES IN DATABASE SKI_RESORT;
  ```
- [ ] **Open all three interfaces:**
  - CoWork tab in Snowsight (agent selected)
  - Terminal with Cortex Code CLI running
  - Desktop app connected
- [ ] **Warehouse running:** `ALTER WAREHOUSE ADHOC_WH RESUME;`
- [ ] **Clear CoWork thread** — Start fresh

---

## Act 1: CoWork (Snowsight) — "The Executive"

**Setup:** Snowsight → CoWork → Select "Alpine Peaks Assistant"

### Prompts (in order):

1. **Revenue overview:**
   > What was our total revenue last season across tickets, rentals, and food & beverage? Break it down by channel.

2. **Weather correlation:**
   > How does snow quality affect our daily attendance? Show me visits by snow condition.

3. **Policy search:**
   > What does our safety policy say about weather zones and avalanche conditions?

4. **Chart:**
   > Show me total visits by day of week as a chart.

5. **Follow-up (thread memory):**
   > For the busiest day, what was our staffing coverage? Were we understaffed?

### Transition line:
> "CoWork is the executive's interface — conversational, visual, zero-code. But what about the engineer who builds the pipeline that powers these answers?"

---

## Act 2: CLI (Terminal) — "The Data Engineer"

**Setup:** Terminal with CoCo CLI active

### Prompts (in order):

1. **Explore:**
   > What tables are in SKI_RESORT? Give me an overview of the data model.

2. **Build pipeline:**
   > Create a dynamic table that shows hourly lift utilization rates. Compare FACT_LIFT_SCANS counts to DIM_LIFT capacity. Flag hours over 95% capacity.

3. **AI functions:**
   > Run sentiment analysis on the tweets in SKI_RESORT.RAW.SOCIAL_MEDIA_TWEETS. For negative ones, extract the responsible department as JSON using AI_COMPLETE.

4. **Lineage:**
   > Show me lineage for FACT_LIFT_SCANS upstream.

   Or run directly:
   ```
   cortex lineage SKI_RESORT.MARTS.FACT_LIFT_SCANS --direction upstream --tree
   ```

5. **Semantic view:**
   > Create a semantic view for DT_LIFT_UTILIZATION with metrics for avg utilization, hours over capacity, and avg wait time.

### Transition line:
> "The CLI is the power tool — pipelines in seconds, AI in one function, lineage on demand. Now what about the analyst who lives in data all day?"

---

## Act 3: Desktop — "The Analyst"

**Setup:** Cortex Code Desktop app, connected

### Prompts (in order):

1. **LTV analysis:**
   > Calculate customer lifetime value by segment. Include ticket sales, F&B, rentals, and lessons. Group by customer_segment and pass holder status.

2. **Anomaly investigation:**
   > Are there days where parking is full but lift usage is low? Cross-reference FACT_PARKING occupancy with lift scan counts. Show the biggest discrepancies.

3. **Season comparison:**
   > Compare 2024-2025 to 2023-2024: total visits, unique visitors, ticket revenue, avg ticket price, F&B revenue. Show absolute and percent change.

4. **Productionize:**
   > Turn that into a stored procedure SP_SEASON_COMPARISON that accepts two season parameters.

### Closing line:
> "From ad-hoc question to reusable data product in two prompts. That's the analyst workflow."

---

## Wrap-Up (2 minutes)

### Key Messages:

1. **One platform, three interfaces** — Same governed data, same semantic layer, same agent. Different UX for different personas.

2. **Same agent everywhere** — The SKI_RESORT_AGENT serves CoWork (chat), CLI (programmatic), and Desktop (analytical). Build once, deploy everywhere.

3. **Full stack in one session:**
   - Executive got answers (CoWork)
   - Engineer built a pipeline (CLI)
   - Analyst investigated an anomaly (Desktop)
   - All in under 30 minutes, all governed

4. **The semantic layer is the connective tissue** — 11 semantic views make the data self-describing. Every interface benefits.

---

## If Things Go Wrong

| Problem | Fallback |
|---------|----------|
| Agent times out | Run the query directly via Cortex Analyst: `SELECT * FROM SEMANTIC_VIEW(SKI_RESORT.SEMANTIC.SEM_REVENUE METRICS ticket_revenue DIMENSIONS ticket_category)` |
| Cortex Search returns nothing | Ask a different question: "What are our lift ticket prices?" |
| DT not refreshed yet | Show the DDL and explain TARGET_LAG behavior |
| AI function slow | Explain it's calling an LLM; show a pre-cached result |
| CoWork not available | Use Desktop or CLI for the same prompts |

---

## Objects Built for This Demo

| Object | Type | Schema | Purpose |
|--------|------|--------|---------|
| `SKI_RESORT_AGENT` | Agent | SEMANTIC | Full-featured agent with 14 tools |
| `DT_LIFT_UTILIZATION` | Dynamic Table | MARTS | Hourly lift utilization pipeline |
| `RESORT_DOCS_SEARCH` | Cortex Search | RAW | Policy/FAQ retrieval |
| `SEM_REVENUE` | Semantic View | SEMANTIC | Revenue analytics |
| `SEM_DAILY_SUMMARY` | Semantic View | SEMANTIC | Attendance/visitation |
| `SEM_OPERATIONS` | Semantic View | SEMANTIC | Lift operations |
| + 8 more semantic views | Semantic View | SEMANTIC | Full domain coverage |

---

## Post-Demo Cost Control

```sql
-- Suspend the dynamic table after demo
ALTER DYNAMIC TABLE SKI_RESORT.MARTS.DT_LIFT_UTILIZATION SUSPEND;

-- Suspend warehouse
ALTER WAREHOUSE ADHOC_WH SUSPEND;
```
