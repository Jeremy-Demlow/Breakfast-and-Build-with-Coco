"""
Alpine Peaks — Peak Season Operations Dashboard
Multi-page executive dashboard for ski resort operations.
"""

import streamlit as st
import pandas as pd
import plotly.express as px
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from utils.theme import apply_ski_theme, format_currency, format_pct, COLORS, PLOTLY_LAYOUT, season_selector
from utils.queries import (
    get_available_seasons,
    get_executive_summary,
    get_ticket_revenue,
    get_fnb_revenue,
    get_lift_utilization,
)

st.set_page_config(
    page_title="Alpine Peaks Ops",
    page_icon="⛷️",
    layout="wide",
    initial_sidebar_state="expanded",
)
apply_ski_theme()

# --- Sidebar: Season selector ---
st.sidebar.title("Alpine Peaks")
st.sidebar.caption("Peak Season Operations")

seasons = get_available_seasons()
selected_season = season_selector(seasons)

st.sidebar.divider()
st.sidebar.markdown("### Navigation")
st.sidebar.markdown(
    """
    - **Home** — Executive KPIs
    - **Lift Operations** — Utilization & capacity
    - **Revenue** — Tickets & F&B trends
    - **Weather & Safety** — Conditions & incidents
    - **Guest Experience** — Feedback & NPS
    """
)

# --- Main content ---
st.title("Peak Season Executive Summary")
st.caption(f"Season: {selected_season} | Peak months: Nov–Mar")

# KPI metrics
summary = get_executive_summary(selected_season)

col1, col2, col3, col4 = st.columns(4)
col1.metric(
    "Ticket Revenue",
    format_currency(summary["TOTAL_TICKET_REVENUE"]),
)
col2.metric(
    "F&B Revenue",
    format_currency(summary["TOTAL_FNB_REVENUE"]),
)
col3.metric(
    "Avg Lift Utilization",
    format_pct(summary["AVG_LIFT_UTILIZATION"]),
)
col4.metric(
    "Hours Over Capacity",
    f"{int(summary['CAPACITY_EXCEEDED_COUNT']):,}",
)

st.divider()

# Alert cards
alert_col1, alert_col2, alert_col3 = st.columns(3)
with alert_col1:
    st.markdown(
        f"""
        <div style="background:#1A1F2E; border-left:4px solid {COLORS['danger']};
                    padding:12px 16px; border-radius:8px;">
            <div style="color:#90CAF9; font-size:0.8rem;">SAFETY INCIDENTS</div>
            <div style="font-size:1.4rem; font-weight:700;">{int(summary['INCIDENT_COUNT']):,}</div>
            <div style="color:#999; font-size:0.75rem;">Total this season</div>
        </div>
        """,
        unsafe_allow_html=True,
    )
with alert_col2:
    st.markdown(
        f"""
        <div style="background:#1A1F2E; border-left:4px solid {COLORS['warning']};
                    padding:12px 16px; border-radius:8px;">
            <div style="color:#90CAF9; font-size:0.8rem;">UNRESOLVED FEEDBACK</div>
            <div style="font-size:1.4rem; font-weight:700;">{int(summary['UNRESOLVED_FEEDBACK_COUNT']):,}</div>
            <div style="color:#999; font-size:0.75rem;">Needs attention</div>
        </div>
        """,
        unsafe_allow_html=True,
    )
with alert_col3:
    combined_rev = summary["TOTAL_TICKET_REVENUE"] + summary["TOTAL_FNB_REVENUE"]
    st.markdown(
        f"""
        <div style="background:#1A1F2E; border-left:4px solid {COLORS['success']};
                    padding:12px 16px; border-radius:8px;">
            <div style="color:#90CAF9; font-size:0.8rem;">COMBINED REVENUE</div>
            <div style="font-size:1.4rem; font-weight:700;">{format_currency(combined_rev)}</div>
            <div style="color:#999; font-size:0.75rem;">Tickets + Food & Beverage</div>
        </div>
        """,
        unsafe_allow_html=True,
    )

st.divider()

# Revenue trend chart
st.subheader("Daily Revenue Trend — Peak Season")

ticket_df = get_ticket_revenue(selected_season)
fnb_df = get_fnb_revenue(selected_season)

if len(ticket_df) > 0 and len(fnb_df) > 0:
    daily_ticket = ticket_df.groupby("FULL_DATE")["DAILY_TICKET_REVENUE"].sum().reset_index()
    daily_fnb = fnb_df.groupby("FULL_DATE")["DAILY_FNB_REVENUE"].sum().reset_index()

    merged = daily_ticket.merge(daily_fnb, on="FULL_DATE", how="outer").fillna(0)
    merged = merged.sort_values("FULL_DATE")

    fig = px.line(
        merged.melt(id_vars="FULL_DATE", var_name="Revenue Type", value_name="Revenue"),
        x="FULL_DATE",
        y="Revenue",
        color="Revenue Type",
        color_discrete_map={
            "DAILY_TICKET_REVENUE": COLORS["primary"],
            "DAILY_FNB_REVENUE": COLORS["secondary"],
        },
        labels={"FULL_DATE": "Date", "Revenue": "Daily Revenue ($)"},
    )
    fig.update_layout(**PLOTLY_LAYOUT, height=350)
    fig.for_each_trace(
        lambda t: t.update(
            name="Tickets" if "TICKET" in t.name else "Food & Beverage"
        )
    )
    st.plotly_chart(fig, use_container_width=True)
else:
    st.info("No revenue data available for this season yet.")

st.divider()

# Top lifts by utilization (quick preview)
st.subheader("Top 5 Lifts by Peak Utilization")

lift_df = get_lift_utilization(selected_season)
if len(lift_df) > 0:
    top_lifts = (
        lift_df.groupby("LIFT_NAME")["UTILIZATION_PCT"]
        .max()
        .sort_values(ascending=False)
        .head(5)
        .reset_index()
    )
    top_lifts.columns = ["Lift", "Peak Utilization %"]

    fig2 = px.bar(
        top_lifts,
        x="Peak Utilization %",
        y="Lift",
        orientation="h",
        color_discrete_sequence=[COLORS["primary"]],
    )
    fig2.update_layout(**PLOTLY_LAYOUT, height=250, showlegend=False)
    st.plotly_chart(fig2, use_container_width=True)
else:
    st.info("No lift utilization data available for this season yet.")
