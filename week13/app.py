"""Palmer Penguins Explorer (STAT 540, Exercise P13.1)."""

from pathlib import Path

import pandas as pd
import plotly.express as px
import streamlit as st

LABELS = {
    "bill_length_mm": "Bill length (mm)",
    "bill_depth_mm": "Bill depth (mm)",
    "flipper_length_mm": "Flipper length (mm)",
    "body_mass_g": "Body mass (g)",
}
# Colorblind-safe (Okabe-Ito); marker shapes repeat the species encoding
COLORS = {"Adelie": "#E69F00", "Chinstrap": "#0072B2", "Gentoo": "#009E73"}
SYMBOLS = {"Adelie": "circle", "Chinstrap": "diamond", "Gentoo": "square"}

st.set_page_config(page_title="Palmer Penguins Explorer", layout="wide")
st.title("Palmer Penguins Explorer")
st.write("Compare body measurements of three penguin species from the Palmer Archipelago, Antarctica.")


@st.cache_data
def load_data() -> pd.DataFrame:
    # Path relative to this file, so it works locally and when deployed
    data = pd.read_csv(Path(__file__).parent / "penguins.csv")
    return data.dropna(subset=list(LABELS))


df = load_data()

# Sidebar
st.sidebar.header("Filters")
species = st.sidebar.multiselect("Species", sorted(df["species"].unique()),
                                 default=sorted(df["species"].unique()))
islands = st.sidebar.multiselect("Island", sorted(df["island"].unique()),
                                 default=sorted(df["island"].unique()))
mass_min, mass_max = int(df["body_mass_g"].min()), int(df["body_mass_g"].max())
mass = st.sidebar.slider("Body mass (g)", mass_min, mass_max, (mass_min, mass_max), step=50)

st.sidebar.header("Chart")
x = st.sidebar.selectbox("Horizontal axis", list(LABELS), index=2, format_func=LABELS.get)
y = st.sidebar.selectbox("Vertical axis", list(LABELS), index=0, format_func=LABELS.get)

filtered = df[df["species"].isin(species)
              & df["island"].isin(islands)
              & df["body_mass_g"].between(*mass)]

if filtered.empty:
    st.warning("No penguins match these filters. Select more species or islands, "
               "or widen the body mass range.")
    st.stop()

# Main content
col1, col2, col3 = st.columns(3)
col1.metric("Penguins shown", len(filtered))
col2.metric("Average body mass", f"{filtered['body_mass_g'].mean():,.0f} g")
col3.metric("Average flipper length", f"{filtered['flipper_length_mm'].mean():.1f} mm")

if x == y:
    # A scatterplot of a variable against itself says nothing, so show its distribution
    st.info("Both axes use the same measurement, so its distribution is shown instead.")
    fig = px.histogram(filtered, x=x, color="species", barmode="overlay",
                       color_discrete_map=COLORS, pattern_shape="species",
                       labels={**LABELS, "species": "Species"},
                       title=f"Distribution of {LABELS[x].lower()}")
    fig.update_yaxes(title="Number of penguins")
else:
    fig = px.scatter(filtered, x=x, y=y, color="species", symbol="species",
                     color_discrete_map=COLORS, symbol_map=SYMBOLS,
                     hover_data=["island", "sex"],
                     labels={**LABELS, "species": "Species", "island": "Island", "sex": "Sex"},
                     title=f"{LABELS[y]} vs. {LABELS[x].lower()}")
st.plotly_chart(fig)

st.subheader("Average measurements by species")
summary = filtered.groupby("species")[list(LABELS)].mean().round(1)
summary.insert(0, "Count", filtered.groupby("species").size())
st.dataframe(summary.rename(columns=LABELS).rename_axis("Species"))

st.caption("Data: palmerpenguins (Gorman, Williams and Fraser; Palmer Station LTER), 2007-2009.")
