# Palmer Penguins Explorer (STAT 540, Exercise R13.1)

library(shiny)
library(ggplot2)
library(palmerpenguins)

measures <- c("Bill length (mm)"    = "bill_length_mm",
              "Bill depth (mm)"     = "bill_depth_mm",
              "Flipper length (mm)" = "flipper_length_mm",
              "Body mass (g)"       = "body_mass_g")
label_of <- function(v) names(measures)[measures == v]

data <- penguins[complete.cases(penguins[, unname(measures)]), ]
species_names <- levels(data$species)

# Colorblind-safe (Okabe-Ito); point shapes repeat the species encoding
colors <- c(Adelie = "#E69F00", Chinstrap = "#0072B2", Gentoo = "#009E73")
shapes <- c(Adelie = 16, Chinstrap = 17, Gentoo = 15)

ui <- fluidPage(
  titlePanel("Palmer Penguins Explorer: compare species measurements"),
  sidebarLayout(
    sidebarPanel(
      checkboxGroupInput("species", "Species", species_names, selected = species_names),
      selectInput("x", "Horizontal axis", measures, selected = "flipper_length_mm"),
      selectInput("y", "Vertical axis", measures, selected = "bill_length_mm"),
      checkboxInput("trend", "Show a straight trend line for each species", value = FALSE)
    ),
    mainPanel(
      plotOutput("plot", height = "450px"),
      h4(textOutput("count")),
      tableOutput("stats"),
      helpText("Data: palmerpenguins (Palmer Station, Antarctica), 2007-2009.")
    )
  )
)

server <- function(input, output, session) {
  filtered <- reactive({
    d <- data[data$species %in% input$species, ]
    validate(need(nrow(d) > 0, "Select at least one species."))
    d
  })

  output$plot <- renderPlot({
    p <- ggplot(filtered(), aes(.data[[input$x]], .data[[input$y]],
                                color = species, shape = species)) +
      geom_point(size = 2.5, alpha = 0.8) +
      scale_color_manual(values = colors) +
      scale_shape_manual(values = shapes) +
      labs(title = paste(label_of(input$y), "vs.", label_of(input$x)),
           x = label_of(input$x), y = label_of(input$y),
           color = "Species", shape = "Species") +
      theme_minimal(base_size = 15)
    if (input$trend) {
      p <- p + geom_smooth(method = "lm", formula = y ~ x, se = FALSE)
    }
    p
  })

  output$count <- renderText(paste("Penguins shown:", nrow(filtered())))

  output$stats <- renderTable({
    d <- filtered()
    d$species <- droplevels(d$species)
    means <- aggregate(d[unname(measures)], by = list(Species = d$species), FUN = mean)
    names(means)[-1] <- paste("Average", tolower(names(measures)))
    means
  }, digits = 1, striped = TRUE)
}

shinyApp(ui, server)
