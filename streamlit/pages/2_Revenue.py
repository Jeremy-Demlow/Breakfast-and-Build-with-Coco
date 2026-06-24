"""Revenue Analytics — ticket sales and food & beverage trends."""

import streamlit as st
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
from plotly.subplots import make_subplots
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1]))

from utils.theme import (
    apply_ski_theme, format_currency, COLORS, PLOTLY_LAYOUT, season_selector
)
from utils.queries import (
    get_available_seasons, get_ticket_revenue, get_fnb_revenue, get_ticket_channel_mix
)

st.set_page_config(page_title="Revenue Analytics", page_icon="💰", layout="wide")
apply_ski_theme()

seasons = get_available_seasons()
selected_season = season_selector(seasons)

st.title("Revenue Analytics")
st.caption(f"Ticket & Food/Beverage performance for {selected_season}")

ticket_df = get_ticket_revenue(selected_season)
fnb_df = get_fnb_revenue(selected_season)

if len(ticket_df) == 0 and len(fnb_df) == 0:
    st.warning("No revenue data available for this season.")
    st.stop()

# --- KPI Row ---
total_ticket = ticket_df["DAILY_TICKET_REVENUE"].sum() if len(ticket_df) > 0 else 0
total_fnb = fnb_df["DAILY_FNB_REVENUE"].sum() if len(fnb_df) > 0 else 0
total_tickets_sold = ticket_df["TICKETS_SOLD"].sum() if len(ticket_df) > 0 else 0
avg_ticket_price = total_ticket / total_tickets_sold if total_tickets_sold > 0 else 0

col1, col2, col3, col4 = st.columns(4)
col1.metric("Total Ticket Revenue", format_currency(total_ticket))
col2.metric("Total F&B Revenue", format_currency(total_fnb))
col3.metric("Tickets Sold", f"{int(total_tickets_sold):,}")
col4.metric("Avg Ticket Price", f"${avg_ticket_price:.0f}")

st.divider()

# --- Dual-axis daily revenue chart ---
st.subheader("Daily Revenue — Tickets vs Food & Beverage")

if len(ticket_df) > 0 and len(fnb_df) > 0:
    daily_ticket = ticket_df.groupby("FULL_DATE")["DAILY_TICKET_REVENUE"].sum().reset_index()
    daily_fnb = fnb_df.groupby("FULL_DATE")["DAILY_FNB_REVENUE"].sum().reset_index()
    merged = daily_ticket.merge(daily_fnb, on="FULL_DATE", how="outer").fillna(0).sort_values("FULL_DATE")

    fig = make_subplots(specs=[[{"secondary_y": True}]])
    fig.add_trace(
        go.Scatter(
            x=merged["FULL_DATE"], y=merged["DAILY_TICKET_REVENUE"],
            name="Ticket Revenue", line=dict(color=COLORS["primary"], width=2),
        ),
        secondary_y=False,
    )
    fig.add_trace(
        go.Scatter(
            x=merged["FULL_DATE"], y=merged["DAILY_FNB_REVENUE"],
            name="F&B Revenue", line=dict(color=COLORS["secondary"], width=2),
        ),
        secondary_y=True,
    )
    fig.update_layout(**PLOTLY_LAYOUT, height=380)
    fig.update_yaxes(title_text="Ticket Revenue ($)", secondary_y=False)
    fig.update_yaxes(title_text="F&B Revenue ($)", secondary_y=True)
    st.plotly_chart(fig, use_container_width=True)

st.divider()

# --- Monthly Breakdown ---
st.subheader("Monthly Revenue Breakdown")

if len(ticket_df) > 0:
    monthly_ticket = (
        ticket_df.groupby(["MONTH_NUM", "MONTH_NAME"])["DAILY_TICKET_REVENUE"]
        .sum()
        .reset_index()
        .sort_values("MONTH_NUM")
    )
    monthly_fnb = (
        fnb_df.groupby(["MONTH_NUM", "MONTH_NAME"])["DAILY_FNB_REVENUE"]
        .sum()
        .reset_index()
        .sort_values("MONTH_NUM")
    ) if len(fnb_df) > 0 else pd.DataFrame()

    month_cols = st.columns(len(monthly_ticket))
    for i, (_, row) in enumerate(monthly_ticket.iterrows()):
        fnb_val = 0
        if len(monthly_fnb) > 0:
            fnb_match = monthly_fnb[monthly_fnb["MONTH_NUM"] == row["MONTH_NUM"]]
            if len(fnb_match) > 0:
                fnb_val = fnb_match.iloc[0]["DAILY_FNB_REVENUE"]
        with month_cols[i]:
            st.metric(row["MONTH_NAME"], format_currency(row["DAILY_TICKET_REVENUE"]))
            st.caption(f"F&B: {format_currency(fnb_val)}")

st.divider()

# --- F&B by Category ---
st.subheader("F&B Revenue by Category")

col_left, col_right = st.columns(2)

if len(fnb_df) > 0:
    cat_revenue = (
        fnb_df.groupby("PRODUCT_CATEGORY")["DAILY_FNB_REVENUE"]
        .sum()
        .sort_values(ascending=False)
        .reset_index()
    )

    with col_left:
        fig2 = px.bar(
            cat_revenue,
            x="DAILY_FNB_REVENUE",
            y="PRODUCT_CATEGORY",
            orientation="h",
            color_discrete_sequence=[COLORS["primary"]],
            labels={"DAILY_FNB_REVENUE": "Total Revenue ($)", "PRODUCT_CATEGORY": "Category"},
        )
        fig2.update_layout(**PLOTLY_LAYOUT, height=300, showlegend=False)
        st.plotly_chart(fig2, use_container_width=True)

    # Purchase Channel Mix
    with col_right:
        channel_df = get_ticket_channel_mix(selected_season)
        if len(channel_df) > 0:
            fig3 = px.pie(
                channel_df,
                values="TOTAL_REVENUE",
                names="PURCHASE_CHANNEL",
                color_discrete_sequence=[COLORS["primary"], COLORS["secondary"], COLORS["success"], COLORS["info"]],
                hole=0.4,
            )
            fig3.update_layout(**PLOTLY_LAYOUT, height=300)
            fig3.update_traces(textposition="inside", textinfo="percent+label")
            st.plotly_chart(fig3, use_container_width=True)
            st.caption("Ticket Purchase Channel Mix")

st.divider()

# --- Top Revenue Days ---
st.subheader("Top 10 Revenue Days")

if len(ticket_df) > 0:
    daily_ticket_full = ticket_df.groupby(["FULL_DATE", "DAY_NAME", "IS_WEEKEND", "IS_HOLIDAY"]).agg(
        ticket_rev=("DAILY_TICKET_REVENUE", "sum"),
        tickets=("TICKETS_SOLD", "sum"),
    ).reset_index()

    if len(fnb_df) > 0:
        daily_fnb_agg = fnb_df.groupby("FULL_DATE")["DAILY_FNB_REVENUE"].sum().reset_index()
        daily_ticket_full = daily_ticket_full.merge(daily_fnb_agg, on="FULL_DATE", how="left").fillna(0)
        daily_ticket_full["combined_rev"] = daily_ticket_full["ticket_rev"] + daily_ticket_full["DAILY_FNB_REVENUE"]
    else:
        daily_ticket_full["DAILY_FNB_REVENUE"] = 0
        daily_ticket_full["combined_rev"] = daily_ticket_full["ticket_rev"]

    top_days = daily_ticket_full.nlargest(10, "combined_rev")[
        ["FULL_DATE", "DAY_NAME", "IS_WEEKEND", "IS_HOLIDAY", "ticket_rev", "DAILY_FNB_REVENUE", "combined_rev", "tickets"]
    ]
    top_days.columns = ["Date", "Day", "Weekend", "Holiday", "Ticket Rev", "F&B Rev", "Combined Rev", "Tickets Sold"]

    st.dataframe(
        top_days.style.format({
            "Ticket Rev": "${:,.0f}",
            "F&B Rev": "${:,.0f}",
            "Combined Rev": "${:,.0f}",
            "Tickets Sold": "{:,.0f}",
        }),
        use_container_width=True,
        hide_index=True,
    )
