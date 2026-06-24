"""Lift Operations — utilization deep-dive with heatmaps and capacity alerts."""

import streamlit as st
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1]))

from utils.theme import (
    apply_ski_theme, format_pct, COLORS, UTILIZATION_COLORS, PLOTLY_LAYOUT, season_selector
)
from utils.queries import get_available_seasons, get_lift_utilization

st.set_page_config(page_title="Lift Operations", page_icon="🚡", layout="wide")
apply_ski_theme()

# Sidebar
seasons = get_available_seasons()
selected_season = season_selector(seasons)

st.title("Lift Operations")
st.caption(f"Utilization analysis for {selected_season} peak season")

lift_df = get_lift_utilization(selected_season)

if len(lift_df) == 0:
    st.warning("No lift utilization data for this season.")
    st.stop()

# Sidebar filters
st.sidebar.divider()
st.sidebar.subheader("Filters")

lift_types = ["All"] + sorted(lift_df["LIFT_TYPE"].dropna().unique().tolist())
sel_lift_type = st.sidebar.selectbox("Lift Type", lift_types)

difficulties = ["All"] + sorted(lift_df["DIFFICULTY_ACCESS"].dropna().unique().tolist())
sel_difficulty = st.sidebar.selectbox("Difficulty Access", difficulties)

terrain_types = ["All"] + sorted(lift_df["TERRAIN_TYPE"].dropna().unique().tolist())
sel_terrain = st.sidebar.selectbox("Terrain Type", terrain_types)

# Apply filters
filtered = lift_df.copy()
if sel_lift_type != "All":
    filtered = filtered[filtered["LIFT_TYPE"] == sel_lift_type]
if sel_difficulty != "All":
    filtered = filtered[filtered["DIFFICULTY_ACCESS"] == sel_difficulty]
if sel_terrain != "All":
    filtered = filtered[filtered["TERRAIN_TYPE"] == sel_terrain]

# --- KPI row ---
col1, col2, col3, col4 = st.columns(4)
col1.metric("Avg Utilization", format_pct(filtered["UTILIZATION_PCT"].mean()))
col2.metric("Peak Utilization", format_pct(filtered["UTILIZATION_PCT"].max()))
col3.metric("Hours Over Capacity", f"{int(filtered['CAPACITY_EXCEEDED'].sum()):,}")
col4.metric("Avg Wait (min)", f"{filtered['AVG_WAIT_MINUTES'].mean():.1f}")

st.divider()

# --- Peak Utilization by Lift (horizontal bar) ---
st.subheader("Peak Utilization by Lift")

peak_by_lift = (
    filtered.groupby(["LIFT_NAME", "UTILIZATION_LEVEL"])["UTILIZATION_PCT"]
    .max()
    .reset_index()
    .sort_values("UTILIZATION_PCT", ascending=True)
)
# Use the highest utilization level for coloring
lift_max = filtered.groupby("LIFT_NAME").agg(
    peak_util=("UTILIZATION_PCT", "max"),
    dominant_level=("UTILIZATION_LEVEL", lambda x: x.value_counts().index[0])
).reset_index().sort_values("peak_util", ascending=True)

fig1 = px.bar(
    lift_max,
    x="peak_util",
    y="LIFT_NAME",
    orientation="h",
    color="dominant_level",
    color_discrete_map=UTILIZATION_COLORS,
    labels={"peak_util": "Peak Utilization %", "LIFT_NAME": "Lift", "dominant_level": "Level"},
)
fig1.update_layout(**PLOTLY_LAYOUT, height=max(400, len(lift_max) * 30))
st.plotly_chart(fig1, use_container_width=True)

st.divider()

# --- Hourly Heatmap ---
st.subheader("Utilization Heatmap — Lift x Hour")

heatmap_data = (
    filtered.groupby(["LIFT_NAME", "SCAN_HOUR"])["UTILIZATION_PCT"]
    .mean()
    .reset_index()
    .pivot(index="LIFT_NAME", columns="SCAN_HOUR", values="UTILIZATION_PCT")
    .fillna(0)
)

fig2 = px.imshow(
    heatmap_data,
    labels=dict(x="Hour of Day", y="Lift", color="Avg Util %"),
    color_continuous_scale=["#0D47A1", "#1E88E5", "#FF9800", "#EF5350"],
    aspect="auto",
)
fig2.update_layout(**PLOTLY_LAYOUT, height=max(400, len(heatmap_data) * 28))
st.plotly_chart(fig2, use_container_width=True)

st.divider()

# --- Weekend vs Weekday comparison ---
st.subheader("Weekend vs Weekday Utilization")

col_left, col_right = st.columns(2)

weekend_avg = filtered.groupby(["LIFT_NAME", "IS_WEEKEND"])["UTILIZATION_PCT"].mean().reset_index()
weekend_avg["Day Type"] = weekend_avg["IS_WEEKEND"].map({True: "Weekend", False: "Weekday"})

fig3 = px.bar(
    weekend_avg,
    x="LIFT_NAME",
    y="UTILIZATION_PCT",
    color="Day Type",
    barmode="group",
    color_discrete_map={"Weekend": COLORS["secondary"], "Weekday": COLORS["primary"]},
    labels={"UTILIZATION_PCT": "Avg Utilization %", "LIFT_NAME": "Lift"},
)
fig3.update_layout(**PLOTLY_LAYOUT, height=350, xaxis_tickangle=-45)
st.plotly_chart(fig3, use_container_width=True)

st.divider()

# --- Capacity Exceeded Table ---
st.subheader("Capacity Exceeded Records")

critical = filtered[filtered["CAPACITY_EXCEEDED"] == True][
    ["LIFT_NAME", "LIFT_TYPE", "SCAN_DATE", "SCAN_HOUR", "ACTUAL_RIDERS",
     "RATED_CAPACITY", "UTILIZATION_PCT", "MAX_WAIT_MINUTES"]
].sort_values("UTILIZATION_PCT", ascending=False)

if len(critical) > 0:
    st.dataframe(
        critical.head(50).style.format({
            "UTILIZATION_PCT": "{:.1f}%",
            "MAX_WAIT_MINUTES": "{:.0f} min",
            "ACTUAL_RIDERS": "{:,.0f}",
            "RATED_CAPACITY": "{:,.0f}",
        }),
        use_container_width=True,
        hide_index=True,
        height=400,
    )
    st.caption(f"Showing top 50 of {len(critical):,} records where capacity was exceeded.")
else:
    st.success("No capacity exceedances during this season with current filters.")
