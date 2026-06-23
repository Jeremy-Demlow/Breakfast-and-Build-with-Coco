# CoWork Demo Script (Snowsight)
## CoCo Interface: CoWork / Snowflake Intelligence
## Persona: Resort GM / Executive (non-technical)

---

## Pre-Demo Setup

1. Navigate to Snowsight → CoWork
2. Select the **Alpine Peaks Assistant** agent (`SKI_RESORT.SEMANTIC.SKI_RESORT_AGENT`)
3. Ensure your role has USAGE on the agent and all 11 semantic views
4. Start a new thread

---

## Demo Flow (5 prompts, ~8 minutes)

### Beat 1: Revenue Overview (Cortex Analyst → SEM_REVENUE)

**Prompt:**
> What was our total revenue last season across tickets, rentals, and food & beverage? Break it down by channel.

**What to show:**
- Agent routes to ResortRevenue tool
- Returns structured table with revenue by stream and channel
- Mention: "No SQL written. No dashboard built. Just a question."

**Talking Point:**
> "Your CFO asks this every Monday. Today it takes an analyst 20 minutes to pull from Looker. With CoWork, they type the question and get the answer in 5 seconds."

---

### Beat 2: Attendance + Weather Correlation (Multi-tool → DailySummary + WeatherAnalytics)

**Prompt:**
> How does snow quality affect our daily attendance? Show me the relationship between excellent snow days and visitor counts.

**What to show:**
- Agent uses DailySummary semantic view
- Returns data showing visits by snow_condition
- Highlight that `snow_condition` comes from DIM_DATE, demonstrating the star schema

**Talking Point:**
> "This is a multi-table join across 600K+ visit records. The agent understands the star schema and handles the joins automatically."

---

### Beat 3: Policy Search (Cortex Search → RESORT_DOCS_SEARCH)

**Prompt:**
> What does our safety policy say about weather zones and avalanche conditions?

**What to show:**
- Agent switches to ResortDocs (Cortex Search)
- Returns relevant excerpts from the Mountain Safety Guide
- Highlight: no keyword matching needed — semantic retrieval

**Talking Point:**
> "Cortex Search uses hybrid vector + keyword retrieval. Your ops team can ask about any policy in natural language. No more searching through binders."

---

### Beat 4: Chart Generation (Data to Chart)

**Prompt:**
> Show me a chart of total visits by day of week. I want to see the weekend vs weekday pattern.

**What to show:**
- Agent queries DailySummary, then generates a bar chart
- Visual output appears inline in CoWork
- Highlight: no BI tool needed for quick visualizations

**Talking Point:**
> "The GM asks for a chart at 8am before the board meeting. Done. No Tableau login, no waiting for the BI team."

---

### Beat 5: Follow-Up (Thread Memory)

**Prompt:**
> For the busiest day you found, what was our staffing coverage like? Were we understaffed?

**What to show:**
- Agent uses context from previous turn (the busiest day)
- Routes to StaffingAnalytics
- Demonstrates that CoWork maintains conversation thread

**Talking Point:**
> "Notice I didn't repeat which day. The agent remembers our conversation. This is a stateful, multi-turn interaction — not a one-shot query."

---

## Transition to CLI

> "CoWork is the executive's interface. But what about the data engineer who needs to build the pipeline that POWERS these answers? Let me show you the same data through the engineer's lens..."

---

## Fallback Prompts (if something doesn't work)

- "What is our average ticket price by ticket category?"
- "How many unique visitors did we have last season?"
- "What are our lift ticket prices according to the FAQ?"
- "Show me F&B revenue by location as a chart"
