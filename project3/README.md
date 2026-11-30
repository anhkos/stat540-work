# DC Bike Share Demand Explorer

STAT 540 Project 3: an interactive Shiny app for exploring and predicting hourly bike rentals in Washington DC (2011-2012).

**Deployed app:** _not deployed yet_

## Features

- **Explore past demand:** filter by year, season, weather, type of day, and temperature.
- **Predict rentals:** describe an hour and get an expected count with an 80% prediction range.

## Run locally

From this folder, in R:

```r
install.packages(c("shiny", "bslib", "ggplot2", "dplyr", "readr", "rsample"))
shiny::runApp()
```

## Files

| File | Purpose |
|---|---|
| `app.R` | The app |
| `data/hour.csv` | Hourly data |
| `data/Readme.txt` | Dataset documentation from the authors |
| `STAT540_Project3_Brief.qmd` | Design and reflection report |

## Data

Fanaee-T, H. and Gama, J. [Bike Sharing Dataset](https://archive.ics.uci.edu/dataset/275/bike+sharing+dataset), UCI Machine Learning Repository.
