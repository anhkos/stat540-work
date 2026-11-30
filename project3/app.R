# DC Bike Share Demand Explorer
# STAT 540, Project 3
# Data: UCI Bike Sharing Dataset (Capital Bikeshare, Washington DC, 2011-2012)

library(shiny)
library(bslib)
library(ggplot2)
library(dplyr)
library(readr)
library(rsample)

# ---- Data (loaded once, relative path) --------------------------------------

weather_levels <- c("Clear", "Mist", "Rain/snow")
season_levels  <- c("Winter", "Spring", "Summer", "Fall")

bike <- read_csv("data/hour.csv", show_col_types = FALSE) |>
  filter(hum > 0) |>   # one day of failed humidity readings
  mutate(
    season     = factor(season, levels = 1:4, labels = season_levels),
    year       = factor(yr, levels = 0:1, labels = c("2011", "2012")),
    weather    = factor(case_when(weathersit == 1 ~ "Clear",
                                  weathersit == 2 ~ "Mist",
                                  TRUE ~ "Rain/snow"), levels = weather_levels),
    workingday = factor(workingday, levels = 0:1, labels = c("No", "Yes")),
    day_type   = factor(if_else(workingday == "Yes", "Working day", "Weekend / holiday"),
                        levels = c("Working day", "Weekend / holiday")),
    hr_f       = factor(hr, levels = 0:23),
    temp_c     = temp * 41,
    hum_pct    = hum * 100,
    wind_kmh   = windspeed * 67,
    log_cnt    = log(cnt)
  )

# ---- Model (same specification and split as Project 2) ----------------------

set.seed(42)
split <- initial_split(bike, prop = 0.8)
train <- training(split)

fit <- lm(log_cnt ~ temp_c + hum_pct + wind_kmh + season + weather + year +
            workingday * hr_f, data = train)
smear <- mean(exp(residuals(fit)))   # back-transforms log predictions to a mean count

test <- testing(split)
test_mae <- mean(abs(test$cnt - exp(predict(fit, test)) * smear))
test_r2  <- 1 - sum((test$log_cnt - predict(fit, test))^2) /
  sum((test$log_cnt - mean(test$log_cnt))^2)

season_temp_range <- bike |>
  group_by(season) |>
  summarise(lo = min(temp_c), hi = max(temp_c))

temp_limits <- c(floor(min(bike$temp_c)), ceiling(max(bike$temp_c)))
wind_max    <- ceiling(max(bike$wind_kmh))

# ---- Appearance --------------------------------------------------------------

# Colorblind-safe (Okabe-Ito); line type and point shape repeat the encoding
day_colors <- c("Working day" = "#0072B2", "Weekend / holiday" = "#D55E00")
day_lines  <- c("Working day" = "solid",   "Weekend / holiday" = "dashed")
day_shapes <- c("Working day" = 16,        "Weekend / holiday" = 17)

src <- "Source: UCI Bike Sharing Dataset (Capital Bikeshare, 2011-2012)"

hour_label <- function(h) {
  paste0(ifelse(h %% 12 == 0, 12, h %% 12), ifelse(h < 12, " AM", " PM"))
}

hour_scale <- scale_x_continuous(breaks = seq(0, 21, 3), labels = hour_label(seq(0, 21, 3)))

base_theme <- theme_minimal(base_size = 15) +
  theme(legend.position = "top", plot.title.position = "plot",
        panel.grid.minor = element_blank())

# ---- UI ----------------------------------------------------------------------

explore_panel <- nav_panel(
  "Explore past demand",
  layout_sidebar(
    sidebar = sidebar(
      title = "Filter the hours",
      width = 300,
      checkboxGroupInput("years", "Year", c("2011", "2012"),
                         selected = c("2011", "2012"), inline = TRUE),
      checkboxGroupInput("seasons", "Season", season_levels, selected = season_levels),
      checkboxGroupInput("weathers", "Weather", weather_levels, selected = weather_levels),
      checkboxGroupInput("day_types", "Type of day", levels(bike$day_type),
                         selected = levels(bike$day_type)),
      sliderInput("temp_range", "Temperature range (°C)",
                  min = temp_limits[1], max = temp_limits[2], value = temp_limits, step = 1),
      checkboxInput("show_band", "Show middle 50% of hours (shaded)", value = FALSE),
      actionButton("reset", "Reset filters")
    ),
    layout_columns(
      fill = FALSE,
      value_box("Hours matching filters", textOutput("n_hours")),
      value_box("Average rentals per hour", textOutput("avg_rentals")),
      value_box("Busiest hour of day", textOutput("peak_hour"))
    ),
    card(full_screen = TRUE, min_height = "420px",
         card_header("Average rentals by hour of day"),
         plotOutput("hour_plot")),
    layout_columns(
      col_widths = breakpoints(sm = 12, lg = c(7, 5)),
      card(full_screen = TRUE, min_height = "380px",
           card_header("Average rentals by temperature"),
           plotOutput("temp_plot")),
      card(card_header("Summary by weather"), tableOutput("weather_table"))
    )
  )
)

predict_panel <- nav_panel(
  "Predict rentals",
  layout_sidebar(
    sidebar = sidebar(
      title = "Describe an hour",
      width = 300,
      sliderInput("p_hour", "Hour of day (0 = midnight)", 0, 23, 17, step = 1),
      radioButtons("p_day", "Type of day", levels(bike$day_type)),
      selectInput("p_season", "Season", season_levels, selected = "Summer"),
      selectInput("p_weather", "Weather", weather_levels, selected = "Clear"),
      sliderInput("p_temp", "Temperature (°C)",
                  temp_limits[1], temp_limits[2], 22, step = 1),
      sliderInput("p_hum", "Humidity (%)", 10, 100, 60, step = 1),
      sliderInput("p_wind", "Wind speed (km/h)", 0, wind_max, 13, step = 1),
      radioButtons("p_year", "Ridership level of year", c("2011", "2012"),
                   selected = "2012", inline = TRUE)
    ),
    layout_columns(
      fill = FALSE,
      value_box("Expected rentals in this hour", textOutput("pred_value")),
      value_box("Likely range (about 80% of similar hours)", textOutput("pred_range"))
    ),
    uiOutput("pred_warnings"),
    card(full_screen = TRUE, min_height = "420px",
         card_header("Predicted rentals across the whole day, same conditions"),
         plotOutput("pred_plot")),
    p(class = "text-muted",
      sprintf(paste("Linear regression on log(rentals). On held-out data it explains %.0f%%",
                    "of the variation in log rentals, with an average error of about %.0f",
                    "rentals per hour. Predictions are associations, not causes, and only",
                    "describe 2011-2012."), 100 * test_r2, test_mae))
  )
)

about_panel <- nav_panel(
  "About",
  card(
    card_header("About this app"),
    p("This app shows when people rented bikes from Washington DC's Capital Bikeshare",
      "system, and estimates how many rentals to expect in an hour with given conditions."),
    tags$ul(
      tags$li(strong("Explore past demand:"), " filter 2011-2012 hours and compare patterns."),
      tags$li(strong("Predict rentals:"), " describe an hour and see the model's estimate.")
    ),
    p("Data: Fanaee-T and Gama, ",
      tags$a("UCI Bike Sharing Dataset",
             href = "https://archive.ics.uci.edu/dataset/275/bike+sharing+dataset",
             target = "_blank"),
      ". Counts are completed rentals, so they can understate demand when no bikes were available.")
  )
)

ui <- page_navbar(
  title = "DC Bike Share Demand Explorer",
  theme = bs_theme(version = 5, bootswatch = "cosmo"),
  fillable = FALSE,
  explore_panel,
  predict_panel,
  about_panel
)

# ---- Server ------------------------------------------------------------------

server <- function(input, output, session) {

  # ---- Explore tab ----

  observeEvent(input$reset, {
    updateCheckboxGroupInput(session, "years", selected = c("2011", "2012"))
    updateCheckboxGroupInput(session, "seasons", selected = season_levels)
    updateCheckboxGroupInput(session, "weathers", selected = weather_levels)
    updateCheckboxGroupInput(session, "day_types", selected = levels(bike$day_type))
    updateSliderInput(session, "temp_range", value = temp_limits)
    updateCheckboxInput(session, "show_band", value = FALSE)
  })

  # %in% with an empty selection returns no rows, which is handled by need() below
  filtered <- reactive({
    req(input$temp_range)
    bike |>
      filter(year %in% input$years,
             season %in% input$seasons,
             weather %in% input$weathers,
             day_type %in% input$day_types,
             temp_c >= input$temp_range[1],
             temp_c <= input$temp_range[2])
  })

  checked <- reactive({
    d <- filtered()
    validate(need(nrow(d) > 0,
                  "No hours match these filters. Tick at least one box in each group, widen the temperature range, or press Reset filters."))
    d
  })

  by_hour <- reactive({
    checked() |>
      group_by(day_type, hr) |>
      summarise(mean = mean(cnt), q25 = quantile(cnt, 0.25), q75 = quantile(cnt, 0.75),
                n = n(), .groups = "drop")
  })

  output$n_hours <- renderText(format(nrow(filtered()), big.mark = ","))

  output$avg_rentals <- renderText({
    d <- filtered()
    if (nrow(d) == 0) "No data" else format(round(mean(d$cnt)), big.mark = ",")
  })

  output$peak_hour <- renderText({
    d <- filtered()
    if (nrow(d) == 0) return("No data")
    top <- d |> group_by(hr) |> summarise(m = mean(cnt)) |> slice_max(m, n = 1, with_ties = FALSE)
    hour_label(top$hr)
  })

  output$hour_plot <- renderPlot({
    d <- by_hour()
    p <- ggplot(d, aes(hr, mean, color = day_type, linetype = day_type, shape = day_type))
    if (input$show_band) {
      p <- p + geom_ribbon(aes(ymin = q25, ymax = q75, fill = day_type),
                           alpha = 0.15, color = NA)
    }
    p +
      geom_line(linewidth = 1) +
      geom_point(size = 2.5) +
      scale_color_manual(values = day_colors) +
      scale_fill_manual(values = day_colors) +
      scale_linetype_manual(values = day_lines) +
      scale_shape_manual(values = day_shapes) +
      hour_scale +
      expand_limits(y = 0) +
      labs(x = "Hour of day", y = "Average rentals per hour (bikes)",
           color = "Type of day", fill = "Type of day",
           linetype = "Type of day", shape = "Type of day", caption = src) +
      base_theme
  }, alt = "Line chart of average bike rentals for each hour of the day, by type of day")

  output$temp_plot <- renderPlot({
    d <- checked() |>
      mutate(temp_bin = floor(temp_c / 3) * 3 + 1.5) |>
      group_by(day_type, temp_bin) |>
      summarise(mean = mean(cnt), n = n(), .groups = "drop") |>
      filter(n >= 10)
    validate(need(nrow(d) > 0,
                  "Too few matching hours to average by temperature (at least 10 are needed per 3°C band)."))
    ggplot(d, aes(temp_bin, mean, color = day_type, linetype = day_type, shape = day_type)) +
      geom_line(linewidth = 1) +
      geom_point(size = 2.5) +
      scale_color_manual(values = day_colors) +
      scale_linetype_manual(values = day_lines) +
      scale_shape_manual(values = day_shapes) +
      expand_limits(y = 0) +
      labs(x = "Temperature (°C, 3-degree bands)", y = "Average rentals per hour (bikes)",
           color = "Type of day", linetype = "Type of day", shape = "Type of day",
           caption = "Bands with fewer than 10 hours are hidden") +
      base_theme
  }, alt = "Line chart of average bike rentals by temperature, by type of day")

  output$weather_table <- renderTable({
    checked() |>
      group_by(Weather = weather) |>
      summarise(Hours = n(),
                `Average rentals` = round(mean(cnt)),
                `Median rentals` = round(median(cnt)))
  }, striped = TRUE, width = "100%", digits = 0)

  # ---- Predict tab ----

  # One row per hour of the day, all other conditions taken from the inputs
  scenario <- reactive({
    req(input$p_day, input$p_season, input$p_weather, input$p_year)
    validate(
      need(input$p_season %in% season_levels, "Choose a valid season."),
      need(input$p_weather %in% weather_levels, "Choose a valid weather type."),
      need(isTRUE(input$p_hour %in% 0:23), "Hour must be between 0 and 23."),
      need(isTRUE(input$p_temp >= temp_limits[1] && input$p_temp <= temp_limits[2]),
           "Temperature is outside the allowed range."),
      need(isTRUE(input$p_hum >= 10 && input$p_hum <= 100), "Humidity must be 10-100%."),
      need(isTRUE(input$p_wind >= 0 && input$p_wind <= wind_max),
           "Wind speed is outside the allowed range.")
    )
    new <- data.frame(
      hr         = 0:23,
      hr_f       = factor(0:23, levels = 0:23),
      workingday = factor(if (input$p_day == "Working day") "Yes" else "No",
                          levels = c("No", "Yes")),
      season     = factor(input$p_season, levels = season_levels),
      weather    = factor(input$p_weather, levels = weather_levels),
      year       = factor(input$p_year, levels = c("2011", "2012")),
      temp_c     = input$p_temp,
      hum_pct    = input$p_hum,
      wind_kmh   = input$p_wind
    )
    pi <- predict(fit, new, interval = "prediction", level = 0.80)
    new$expected <- exp(pi[, "fit"]) * smear
    new$low      <- exp(pi[, "lwr"])
    new$high     <- exp(pi[, "upr"])
    new
  })

  selected_hour <- reactive(scenario()[scenario()$hr == input$p_hour, ])

  output$pred_value <- renderText({
    paste(format(round(selected_hour()$expected), big.mark = ","), "bikes")
  })

  output$pred_range <- renderText({
    s <- selected_hour()
    paste(format(round(s$low), big.mark = ","), "to", format(round(s$high), big.mark = ","), "bikes")
  })

  output$pred_warnings <- renderUI({
    notes <- character()
    r <- season_temp_range[season_temp_range$season == input$p_season, ]
    if (input$p_temp < r$lo || input$p_temp > r$hi) {
      notes <- c(notes, sprintf(
        "%s hours in the data ranged from %.0f°C to %.0f°C. This temperature is outside that range, so the estimate is a guess beyond the data.",
        input$p_season, r$lo, r$hi))
    }
    if (input$p_hour <= 5) {
      notes <- c(notes, "Overnight predictions (midnight to 5 AM) are less reliable in percentage terms.")
    }
    if (input$p_weather == "Rain/snow") {
      notes <- c(notes, "The model is noticeably less accurate in rain or snow.")
    }
    if (length(notes) == 0) return(NULL)
    div(class = "alert alert-warning", role = "alert",
        strong("Use with caution:"), tags$ul(lapply(notes, tags$li)))
  })

  output$pred_plot <- renderPlot({
    d <- scenario()
    sel <- selected_hour()
    color <- day_colors[[input$p_day]]
    ggplot(d, aes(hr, expected)) +
      geom_ribbon(aes(ymin = low, ymax = high), fill = color, alpha = 0.18) +
      geom_line(color = color, linewidth = 1) +
      geom_vline(xintercept = sel$hr, linetype = "dotted") +
      geom_point(data = sel, size = 5, shape = 21, fill = "white", color = "black", stroke = 1.5) +
      annotate("text", x = sel$hr, y = Inf, vjust = 1.5,
               hjust = if (sel$hr > 17) 1.1 else -0.1,
               label = paste("Selected:", hour_label(sel$hr)), size = 5) +
      hour_scale +
      expand_limits(y = 0) +
      labs(x = "Hour of day", y = "Predicted rentals per hour (bikes)",
           caption = "Line: expected rentals. Shaded area: 80% prediction range.") +
      base_theme
  }, alt = "Line chart of predicted bike rentals for each hour of the day with a shaded 80 percent range")
}

shinyApp(ui, server)
