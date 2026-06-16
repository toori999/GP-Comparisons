repo <- normalizePath(".", winslash = "/", mustWork = TRUE)

read_predictions <- function(name) {
  path <- file.path(repo, "reproducible", "outputs", "predictions", name)
  if (!file.exists(path)) {
    stop("Missing prediction file: ", path, call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE)
}

real_data <- read.csv(
  file.path(repo, "reproducible", "data", "real", "cars-mbart.csv"),
  stringsAsFactors = FALSE
)
x_miles <- -as.numeric(real_data$mileage)
x_all <- (x_miles - min(x_miles)) / (max(x_miles) - min(x_miles))
y_all <- log(as.numeric(real_data$price))

pred <- rbind(
  read_predictions("section4_real_data_matlab_predictions.csv"),
  read_predictions("section4_real_data_predictions.csv")
)
method_order <- c("IP", "CGP", "SR", "BF")
pred <- pred[pred$method %in% method_order, ]
pred$method <- factor(pred$method, levels = method_order)
pred <- pred[order(pred$method, pred$x), ]

out_dir <- file.path(repo, "plots_tas")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
out_paths <- c(
  file.path(out_dir, "car_data_bands_all.pdf"),
  file.path(out_dir, "car_data_bands_all.jpg")
)

line_types <- c(IP = 1, CGP = 2, SR = 3, BF = 4)
line_widths <- c(IP = 2.4, CGP = 2.1, SR = 1.8, BF = 1.5)
band_gray <- c(IP = "gray86", CGP = "gray78", SR = "gray70", BF = "gray62")

draw_car_figure <- function() {
  old_par <- graphics::par(
    mar = c(5.0, 5.0, 1.0, 1.0),
    mgp = c(3.2, 0.9, 0),
    las = 1,
    cex.axis = 1.05,
    cex.lab = 1.15
  )
  on.exit(graphics::par(old_par), add = TRUE)

  graphics::plot(
    x_all, y_all,
    type = "n",
    xlab = "Normalized mileage",
    ylab = "log price"
  )

  for (method in method_order) {
    z <- pred[pred$method == method, ]
    z <- z[order(z$x), ]
    if (!all(is.na(z$lo)) && !all(is.na(z$hi))) {
      graphics::polygon(
        c(z$x, rev(z$x)),
        c(z$lo, rev(z$hi)),
        col = grDevices::adjustcolor(band_gray[[method]], 0.16),
        border = NA
      )
    }
  }

  graphics::points(
    x_all, y_all,
    pch = 16, cex = 0.38, col = grDevices::adjustcolor("gray45", 0.30)
  )

  for (method in method_order) {
    z <- pred[pred$method == method, ]
    z <- z[order(z$x), ]
    graphics::lines(
      z$x, z$mean,
      col = "black",
      lwd = line_widths[[method]],
      lty = line_types[[method]]
    )
  }

  graphics::legend(
    "bottomleft",
    legend = method_order,
    col = "black",
    lwd = line_widths[method_order],
    lty = line_types[method_order],
    bty = "n",
    cex = 1.05
  )
  graphics::grid(col = "gray85", lty = "dotted")
}

grDevices::pdf(
  out_paths[[1]],
  width = 10,
  height = 6.1,
  colormodel = "gray",
  useDingbats = FALSE
)
draw_car_figure()
grDevices::dev.off()

grDevices::jpeg(out_paths[[2]], width = 2400, height = 1464, res = 240, quality = 100)
draw_car_figure()
grDevices::dev.off()

message("Wrote ", paste(out_paths, collapse = " and "))
