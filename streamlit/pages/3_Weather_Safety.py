"""Weather & Safety — conditions monitoring and incident tracking."""

import streamlit as st
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
from plotly.subplots import make_subplots
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1]))

from utils.theme import apply_ski_theme, COLORS, PLOTLY_LAYOUT, season_selector
from utils.queries import get_available_seasons, get_weather_data, get_incidents

st.set_page_config(page_title="Weather & Safety", page_icon="🌨️", layout="wide")
apply_ski_theme()

seasons = get_available_seasons()
selected_season = season_selector(seasons)

st.title("Weather & Safety")
st.caption(f"Mountain conditions and incident tracking for {selected_season}")

weather_df = get_weather_data(selected_season)
incidents_df = get_incidents(selected_season)

# --- Sidebar Filters ---
st.sidebar.divider()
st.sidebar.subheader("Filters")

if len(weather_df) > 0:
    zones = ["All"] + sorted(weather_df["MOUNTAIN_ZONE"].dropna().unique().tolist())
    sel_zone = st.sidebar.selectbox("Mountain Zone", zones)
    if sel_zone != "All":
        weather_df = weather_df[weather_df["MOUNTAIN_ZONE"] == sel_zone]

if len(incidents_df) > 0:
    severities = ["All"] + sorted(incidents_df["SEVERITY"].dropna().unique().tolist())
    sel_severity = st.sidebar.selectbox("Incident Severity", severities)
    if sel_severity != "All":
        incidents_df = incidents_df[incidents_df["SEVERITY"] == sel_severity]

# --- Weather KPI Row ---
if len(weather_df) > 0:
    col1, col2, col3, col4 = st.columns(4)
    col1.metric("Powder Days", f"{int(weather_df['IS_POWDER_DAY'].sum()):,}")
    col2.metric("Avg Snowfall", f"{weather_df['SNOWFALL_INCHES'].mean():.1f}\"")
    col3.metric("Storm Warnings", f"{int(weather_df['STORM_WARNING'].sum()):,}")
    col4.metric("Avg Base Depth", f"{weather_df['BASE_DEPTH_INCHES'].mean():.0f}\"")

    st.divider()

    # --- Temperature + Snowfall Timeline ---
    st.subheader("Temperature & Snowfall Timeline")

    daily_weather = (
        weather_df.groupby("WEATHER_DATE")
        .agg(
            avg_temp=("AVG_TEMP_F", "mean"),
            temp_high=("TEMP_HIGH_F", "max"),
            temp_low=("TEMP_LOW_F", "min"),
            snowfall=("SNOWFALL_INCHES", "sum"),
            base_depth=("BASE_DEPTH_INCHES", "mean"),
        )
        .reset_index()
        .sort_values("WEATHER_DATE")
    )

    fig = make_subplots(specs=[[{"secondary_y": True}]])

    # Temperature range as area
    fig.add_trace(
        go.Scatter(
            x=daily_weather["WEATHER_DATE"], y=daily_weather["temp_high"],
            name="Temp High", line=dict(color=COLORS["danger"], width=1),
            fill=None,
        ),
        secondary_y=False,
    )
    fig.add_trace(
        go.Scatter(
            x=daily_weather["WEATHER_DATE"], y=daily_weather["temp_low"],
            name="Temp Low", line=dict(color=COLORS["primary"], width=1),
            fill="tonexty", fillcolor="rgba(30, 136, 229, 0.15)",
        ),
        secondary_y=False,
    )

    # Snowfall bars
    fig.add_trace(
        go.Bar(
            x=daily_weather["WEATHER_DATE"], y=daily_weather["snowfall"],
            name="Snowfall (in)", marker_color="rgba(255, 255, 255, 0.5)",
            opacity=0.6,
        ),
        secondary_y=True,
    )

    fig.update_layout(**PLOTLY_LAYOUT, height=380)
    fig.update_yaxes(title_text="Temperature (°F)", secondary_y=False)
    fig.update_yaxes(title_text="Snowfall (inches)", secondary_y=True)
    st.plotly_chart(fig, use_container_width=True)

    st.divider()

    # --- Base Depth Trend ---
    st.subheader("Base Depth Over Season")

    fig_depth = px.area(
        daily_weather,
        x="WEATHER_DATE",
        y="base_depth",
        color_discrete_sequence=[COLORS["info"]],
        labels={"WEATHER_DATE": "Date", "base_depth": "Avg Base Depth (inches)"},
    )
    fig_depth.update_layout(**PLOTLY_LAYOUT, height=250, showlegend=False)
    st.plotly_chart(fig_depth, use_container_width=True)

else:
    st.info("No weather data available for this season.")

st.divider()

# --- Incidents Section ---
st.subheader("Safety Incidents")

if len(incidents_df) > 0:
    # Incident KPIs
    icol1, icol2, icol3, icol4 = st.columns(4)
    icol1.metric("Total Incidents", f"{len(incidents_df):,}")
    icol2.metric("Avg Response Time", f"{incidents_df['PATROL_RESPONSE_MINUTES'].mean():.1f} min")
    icol3.metric("Transport Required", f"{int(incidents_df['TRANSPORT_REQUIRED'].sum()):,}")
    icol4.metric("Weather-Related", f"{int(incidents_df['WEATHER_FACTOR'].sum()):,}")

    st.divider()

    # Incidents by severity over time
    col_left, col_right = st.columns(2)

    with col_left:
        st.markdown("**Incidents by Severity (Weekly)**")
        incidents_df["WEEK"] = pd.to_datetime(incidents_df["INCIDENT_DATE"]).dt.to_period("W").dt.start_time
        weekly_severity = (
            incidents_df.groupby(["WEEK", "SEVERITY"])
            .size()
            .reset_index(name="COUNT")
        )
        severity_colors = {"Minor": COLORS["success"], "Moderate": COLORS["warning"],
                          "Major": COLORS["secondary"], "Critical": COLORS["danger"]}
        fig_sev = px.bar(
            weekly_severity,
            x="WEEK",
            y="COUNT",
            color="SEVERITY",
            color_discrete_map=severity_colors,
            labels={"WEEK": "Week", "COUNT": "Incidents"},
        )
        fig_sev.update_layout(**PLOTLY_LAYOUT, height=300, barmode="stack")
        st.plotly_chart(fig_sev, use_container_width=True)

    with col_right:
        st.markdown("**Incidents by Type**")
        by_type = incidents_df["INCIDENT_TYPE"].value_counts().reset_index()
        by_type.columns = ["Type", "Count"]
        fig_type = px.bar(
            by_type,
            x="Count",
            y="Type",
            orientation="h",
            color_discrete_sequence=[COLORS["primary"]],
        )
        fig_type.update_layout(**PLOTLY_LAYOUT, height=300, showlegend=False)
        st.plotly_chart(fig_type, use_container_width=True)

    st.divider()

    # Weather-Incident Correlation
    if len(weather_df) > 0:
        st.subheader("Weather–Incident Correlation")

        daily_incidents = (
            incidents_df.groupby("INCIDENT_DATE")
            .size()
            .reset_index(name="incident_count")
        )
        daily_incidents["INCIDENT_DATE"] = pd.to_datetime(daily_incidents["INCIDENT_DATE"])

        daily_weather_merge = daily_weather.copy()
        daily_weather_merge["WEATHER_DATE"] = pd.to_datetime(daily_weather_merge["WEATHER_DATE"])

        corr_df = daily_weather_merge.merge(
            daily_incidents, left_on="WEATHER_DATE", right_on="INCIDENT_DATE", how="left"
        ).fillna(0)

        fig_corr = px.scatter(
            corr_df,
            x="snowfall",
            y="incident_count",
            size="incident_count",
            color_discrete_sequence=[COLORS["primary"]],
            labels={"snowfall": "Daily Snowfall (in)", "incident_count": "Incidents"},
            opacity=0.7,
        )
        fig_corr.update_layout(**PLOTLY_LAYOUT, height=300, showlegend=False)
        st.plotly_chart(fig_corr, use_container_width=True)

    st.divider()

    # Storm Warning Log
    st.subheader("Storm Warning Days")
    if len(weather_df) > 0:
        storm_days = weather_df[weather_df["STORM_WARNING"] == True][
            ["WEATHER_DATE", "MOUNTAIN_ZONE", "SNOWFALL_INCHES", "WIND_SPEED_MPH", "TEMP_LOW_F"]
        ].drop_duplicates().sort_values("WEATHER_DATE", ascending=False)

        if len(storm_days) > 0:
            st.dataframe(
                storm_days.style.format({
                    "SNOWFALL_INCHES": "{:.1f}\"",
                    "WIND_SPEED_MPH": "{:.0f} mph",
                    "TEMP_LOW_F": "{:.0f}°F",
                }),
                use_container_width=True,
                hide_index=True,
                height=300,
            )
        else:
            st.success("No storm warnings recorded this season.")
else:
    st.info("No incident data available for this season.")
