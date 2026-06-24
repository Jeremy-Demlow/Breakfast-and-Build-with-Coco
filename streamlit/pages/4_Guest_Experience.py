"""Guest Experience — feedback, NPS, and sentiment analysis."""

import streamlit as st
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1]))

from utils.theme import apply_ski_theme, COLORS, PLOTLY_LAYOUT, season_selector
from utils.queries import get_available_seasons, get_feedback

st.set_page_config(page_title="Guest Experience", page_icon="⭐", layout="wide")
apply_ski_theme()

seasons = get_available_seasons()
selected_season = season_selector(seasons)

st.title("Guest Experience")
st.caption(f"Feedback, NPS, and sentiment for {selected_season}")

feedback_df = get_feedback(selected_season)

if len(feedback_df) == 0:
    st.warning("No feedback data available for this season.")
    st.stop()

# --- Sidebar Filters ---
st.sidebar.divider()
st.sidebar.subheader("Filters")

segments = ["All"] + sorted(feedback_df["CUSTOMER_SEGMENT"].dropna().unique().tolist())
sel_segment = st.sidebar.selectbox("Customer Segment", segments)

categories = ["All"] + sorted(feedback_df["CATEGORY"].dropna().unique().tolist())
sel_category = st.sidebar.selectbox("Feedback Category", categories)

sentiments = ["All"] + sorted(feedback_df["SENTIMENT"].dropna().unique().tolist())
sel_sentiment = st.sidebar.selectbox("Sentiment", sentiments)

# Apply filters
filtered = feedback_df.copy()
if sel_segment != "All":
    filtered = filtered[filtered["CUSTOMER_SEGMENT"] == sel_segment]
if sel_category != "All":
    filtered = filtered[filtered["CATEGORY"] == sel_category]
if sel_sentiment != "All":
    filtered = filtered[filtered["SENTIMENT"] == sel_sentiment]

# --- NPS Calculation ---
nps_data = filtered[filtered["NPS_SCORE"].notna()].copy()
if len(nps_data) > 0:
    promoters = len(nps_data[nps_data["NPS_SCORE"] >= 9])
    detractors = len(nps_data[nps_data["NPS_SCORE"] <= 6])
    total_nps = len(nps_data)
    nps_score = ((promoters - detractors) / total_nps) * 100
    pct_promoters = (promoters / total_nps) * 100
    pct_detractors = (detractors / total_nps) * 100
    pct_passive = 100 - pct_promoters - pct_detractors
else:
    nps_score = 0
    pct_promoters = pct_detractors = pct_passive = 0

# --- KPI Row ---
col1, col2, col3, col4 = st.columns(4)
col1.metric("NPS Score", f"{nps_score:.0f}")
col2.metric("Avg Rating", f"{filtered['RATING'].mean():.1f} / 5.0")
col3.metric("Total Feedback", f"{len(filtered):,}")
col4.metric("Unresolved", f"{int((~filtered['RESOLVED']).sum()):,}")

st.divider()

# --- NPS Breakdown ---
st.subheader("NPS Breakdown")

nps_col1, nps_col2 = st.columns([1, 2])

with nps_col1:
    # NPS gauge
    nps_color = COLORS["success"] if nps_score >= 50 else (COLORS["warning"] if nps_score >= 0 else COLORS["danger"])
    st.markdown(
        f"""
        <div style="text-align:center; background:#1A1F2E; border-radius:16px; padding:30px;">
            <div style="font-size:3rem; font-weight:800; color:{nps_color};">{nps_score:.0f}</div>
            <div style="color:#90CAF9; font-size:0.9rem; margin-top:8px;">Net Promoter Score</div>
        </div>
        """,
        unsafe_allow_html=True,
    )

with nps_col2:
    nps_breakdown = pd.DataFrame({
        "Category": ["Promoters (9-10)", "Passives (7-8)", "Detractors (0-6)"],
        "Percentage": [pct_promoters, pct_passive, pct_detractors],
    })
    fig_nps = px.bar(
        nps_breakdown,
        x="Percentage",
        y="Category",
        orientation="h",
        color="Category",
        color_discrete_map={
            "Promoters (9-10)": COLORS["success"],
            "Passives (7-8)": COLORS["warning"],
            "Detractors (0-6)": COLORS["danger"],
        },
        text="Percentage",
    )
    fig_nps.update_traces(texttemplate="%{text:.1f}%", textposition="outside")
    fig_nps.update_layout(**PLOTLY_LAYOUT, height=200, showlegend=False)
    st.plotly_chart(fig_nps, use_container_width=True)

st.divider()

# --- Sentiment Trend ---
st.subheader("Weekly Sentiment Trend")

filtered["FEEDBACK_WEEK"] = pd.to_datetime(filtered["FEEDBACK_DATE"]).dt.to_period("W").dt.start_time
weekly_sentiment = (
    filtered.groupby("FEEDBACK_WEEK")
    .agg(avg_sentiment=("SENTIMENT_SCORE", "mean"), count=("FEEDBACK_ID", "count"))
    .reset_index()
    .sort_values("FEEDBACK_WEEK")
)

fig_sent = px.line(
    weekly_sentiment,
    x="FEEDBACK_WEEK",
    y="avg_sentiment",
    markers=True,
    color_discrete_sequence=[COLORS["primary"]],
    labels={"FEEDBACK_WEEK": "Week", "avg_sentiment": "Avg Sentiment Score"},
)
fig_sent.add_hline(y=0, line_dash="dash", line_color="rgba(255,255,255,0.3)")
fig_sent.update_layout(**PLOTLY_LAYOUT, height=300, showlegend=False)
st.plotly_chart(fig_sent, use_container_width=True)

st.divider()

# --- Rating by Category + Feedback Volume ---
col_left, col_right = st.columns(2)

with col_left:
    st.markdown("**Average Rating by Category**")
    cat_ratings = (
        filtered.groupby("CATEGORY")["RATING"]
        .mean()
        .sort_values(ascending=True)
        .reset_index()
    )
    fig_cat = px.bar(
        cat_ratings,
        x="RATING",
        y="CATEGORY",
        orientation="h",
        color_discrete_sequence=[COLORS["primary"]],
        labels={"RATING": "Avg Rating", "CATEGORY": "Category"},
    )
    fig_cat.update_layout(**PLOTLY_LAYOUT, height=300, showlegend=False)
    fig_cat.update_xaxes(range=[0, 5])
    st.plotly_chart(fig_cat, use_container_width=True)

with col_right:
    st.markdown("**Feedback Volume by Type**")
    type_counts = filtered["FEEDBACK_TYPE"].value_counts().reset_index()
    type_counts.columns = ["Type", "Count"]

    type_colors = {"complaint": COLORS["danger"], "suggestion": COLORS["warning"],
                   "compliment": COLORS["success"], "inquiry": COLORS["info"]}
    fig_type = px.bar(
        type_counts,
        x="Count",
        y="Type",
        orientation="h",
        color="Type",
        color_discrete_map=type_colors,
    )
    fig_type.update_layout(**PLOTLY_LAYOUT, height=300, showlegend=False)
    st.plotly_chart(fig_type, use_container_width=True)

st.divider()

# --- Unresolved Feedback Table ---
st.subheader("Unresolved Feedback")

unresolved = filtered[filtered["RESOLVED"] == False][
    ["FEEDBACK_DATE", "CUSTOMER_SEGMENT", "CATEGORY", "SUBCATEGORY",
     "FEEDBACK_TYPE", "RATING", "SENTIMENT", "FEEDBACK_TEXT"]
].sort_values("FEEDBACK_DATE", ascending=False)

if len(unresolved) > 0:
    st.dataframe(
        unresolved.head(30).style.format({"RATING": "{:.1f}"}),
        use_container_width=True,
        hide_index=True,
        height=400,
        column_config={
            "FEEDBACK_TEXT": st.column_config.TextColumn("Feedback", width="large"),
        },
    )
    st.caption(f"Showing {min(30, len(unresolved))} of {len(unresolved):,} unresolved items.")
else:
    st.success("All feedback has been resolved!")

st.divider()

# --- Likelihood to Return Distribution ---
st.subheader("Likelihood to Return (1-10)")

if filtered["LIKELIHOOD_TO_RETURN"].notna().any():
    return_dist = filtered["LIKELIHOOD_TO_RETURN"].value_counts().sort_index().reset_index()
    return_dist.columns = ["Score", "Count"]

    fig_return = px.bar(
        return_dist,
        x="Score",
        y="Count",
        color_discrete_sequence=[COLORS["primary"]],
        labels={"Score": "Likelihood Score", "Count": "Responses"},
    )
    fig_return.update_layout(**PLOTLY_LAYOUT, height=250, showlegend=False)
    st.plotly_chart(fig_return, use_container_width=True)
