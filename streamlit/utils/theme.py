"""Shared color palette, formatters, and CSS for the Peak Season Dashboard."""

import streamlit as st

COLORS = {
    "primary": "#1E88E5",
    "secondary": "#FF9800",
    "success": "#4CAF50",
    "danger": "#EF5350",
    "warning": "#FFC107",
    "info": "#29B6F6",
    "dark": "#1A1F2E",
    "light": "#FAFAFA",
}

UTILIZATION_COLORS = {
    "CRITICAL": "#EF5350",
    "HIGH": "#FF9800",
    "MODERATE": "#1E88E5",
    "LOW": "#4CAF50",
}

PLOTLY_LAYOUT = dict(
    font=dict(family="Inter, sans-serif", color="#FAFAFA"),
    paper_bgcolor="rgba(0,0,0,0)",
    plot_bgcolor="rgba(0,0,0,0)",
    xaxis=dict(gridcolor="rgba(255,255,255,0.08)"),
    yaxis=dict(gridcolor="rgba(255,255,255,0.08)"),
    margin=dict(l=40, r=20, t=40, b=40),
    legend=dict(orientation="h", yanchor="bottom", y=1.02, xanchor="right", x=1),
)


def format_currency(val: float) -> str:
    if abs(val) >= 1_000_000:
        return f"${val / 1_000_000:.1f}M"
    if abs(val) >= 1_000:
        return f"${val / 1_000:.0f}K"
    return f"${val:,.0f}"


def format_pct(val: float) -> str:
    return f"{val:.1f}%"


def season_selector(seasons: list[str]) -> str:
    """Render the sidebar season selector with session_state persistence."""
    if "selected_season" not in st.session_state:
        # Default to 2025-2026 season if available
        default = "2025-2026"
        st.session_state.selected_season = default if default in seasons else (seasons[0] if seasons else "")

    idx = 0
    if st.session_state.selected_season in seasons:
        idx = seasons.index(st.session_state.selected_season)

    selected = st.sidebar.selectbox(
        "Ski Season",
        seasons,
        index=idx,
        key="season_select",
        help="Select the ski season to analyze (Nov–Apr)",
    )
    st.session_state.selected_season = selected
    return selected


def apply_ski_theme():
    st.markdown(
        """
        <style>
        [data-testid="stMetric"] {
            background: linear-gradient(135deg, #1A1F2E 0%, #0E1117 100%);
            border: 1px solid rgba(30, 136, 229, 0.3);
            border-radius: 12px;
            padding: 16px 20px;
        }
        [data-testid="stMetricLabel"] {
            font-size: 0.85rem;
            color: #90CAF9;
        }
        [data-testid="stMetricValue"] {
            font-size: 1.8rem;
            font-weight: 700;
        }
        div[data-testid="stSidebarContent"] {
            background: linear-gradient(180deg, #0D1B2A 0%, #1A1F2E 100%);
        }
        h1, h2, h3 {
            color: #E3F2FD !important;
        }
        .stTabs [data-baseweb="tab-list"] {
            gap: 8px;
        }
        .stTabs [data-baseweb="tab"] {
            border-radius: 8px;
        }
        </style>
        """,
        unsafe_allow_html=True,
    )
