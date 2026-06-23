# Desktop Demo Script (Cortex Code Desktop)
## CoCo Interface: Cortex Code Desktop App
## Persona: Data Analyst / Power User

---

## Pre-Demo Setup

1. Open Cortex Code Desktop
2. Connect to your Snowflake account
3. Optionally: have the SKI_RESORT SQL files open in the sidebar for file context
4. This demo shows persistent workspace + multi-step investigation

---

## Demo Flow (4 beats, ~10 minutes)

### Beat 1: Multi-Table Customer LTV Analysis

**Prompt:**
> I want to understand customer lifetime value by segment. Factor in all revenue streams: ticket sales (FACT_TICKET_SALES.PURCHASE_AMOUNT), food & beverage (FACT_FOOD_BEVERAGE.TOTAL_AMOUNT), rentals (FACT_RENTALS.RENTAL_AMOUNT), and lesson revenue (FACT_LESSONS.TOTAL_LESSON_REVENUE). Join through DIM_CUSTOMER to get the segment. Show me LTV by customer_segment and whether they're a pass holder.

**What happens:**
- CoCo writes a complex 4-way join through DIM_CUSTOMER
- Aggregates all revenue streams per customer
- Groups by segment + pass holder status
- Returns a clear table showing LTV differences

**Talking Point:**
> "Four fact tables, one dimension, proper star-schema joins. The analyst types the business question — CoCo handles the SQL engineering. No StackOverflow. No guessing at join keys."

**Follow-up:**
> What's the average number of visits per segment? I want to see revenue per visit too.

---

### Beat 2: Anomaly Investigation — Parking vs. Lift Correlation

**Prompt:**
> I want to investigate something. Are there days where our parking lots are full but lift utilization is low? That might indicate people are coming for non-ski activities or we have a bottleneck. Cross-reference FACT_PARKING occupancy with lift scan counts from FACT_LIFT_SCANS for the same dates. Show me the biggest discrepancies.

**What happens:**
- CoCo joins parking data (65K rows) with lift scan aggregates (9.6M scans)
- Identifies dates where parking occupancy > 90% but lift scans are below average
- Returns ranked results showing the anomaly dates
- May suggest hypotheses (events, weather, holidays)

**Talking Point:**
> "This is a real analytical investigation. The analyst has a hunch — CoCo turns it into a query. Across 10 million rows. In seconds. This is the kind of question that used to take an afternoon."

**Follow-up:**
> For those anomaly dates, what was the weather like? Were any lifts down for maintenance?

---

### Beat 3: Period-over-Period Comparison

**Prompt:**
> Compare the 2024-2025 season to 2023-2024 across these KPIs: total visits, unique visitors, ticket revenue, average ticket price, and F&B revenue. Show the absolute change and percent change for each.

**What happens:**
- CoCo uses DIM_DATE.SKI_SEASON to partition data
- Aggregates metrics across both seasons
- Calculates deltas and percent changes
- Presents a clean comparison table

**Talking Point:**
> "Season-over-season comparison in one prompt. The analyst doesn't need to remember which column is the season identifier or how to calculate percent change correctly. CoCo knows the schema and gets it right."

---

### Beat 4: Generate a Stored Procedure

**Prompt:**
> Take the season comparison query you just wrote and turn it into a stored procedure called SKI_RESORT.MARTS.SP_SEASON_COMPARISON that accepts two season parameters (e.g., '2024-2025' and '2023-2024') and returns the comparison table. Make it reusable for any two seasons.

**What happens:**
- CoCo wraps the previous query into a proper stored procedure
- Parameterizes the season values
- Adds proper RETURNS TABLE definition
- Deploys it (or shows the DDL for review)

**Talking Point:**
> "From ad-hoc question → reusable data product in two prompts. The analyst built something the whole team can use. No engineering ticket. No sprint planning. Ship it now."

---

## Transition / Wrap-Up

> "Three interfaces, one platform, one governed data layer. The executive asks questions in CoWork. The engineer builds pipelines in CLI. The analyst investigates in Desktop. All hitting the same semantic views, same governance, same data."

---

## Fallback Prompts

- "What are the top 10 customers by total lifetime spend?"
- "Show me monthly ticket revenue trends for the last 3 seasons"
- "Which customer segments have the highest pass renewal rate?"
- "Calculate the ROI of our marketing campaigns using FACT_MARKETING"
- "Are there patterns in safety incidents by time of day or lift location?"

---

## Desktop-Specific Features to Highlight

1. **Session persistence** — Close and reopen, your conversation is still there
2. **SQL Playground** — Show the generated SQL, modify it, re-run
3. **File context** — Open `.sql` files alongside chat for reference
4. **Long context** — Desktop handles longer analytical sessions better than web
