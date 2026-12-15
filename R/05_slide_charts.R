# 05_slide_charts.R
# Grayscale charts for the presentation, built from the stored results of 03_final_models.R.
# Writes: output/slides/*.png (background matches the slide background, #F5F5F5)
# Sized so chart text is at least ~24px at the size the images are shown on the slides.

library(sandwich)
library(lmtest)

dir.create("output/slides", showWarnings = FALSE, recursive = TRUE)
bg <- "#F5F5F5"; ink <- "#1C1C1C"; mid <- "#555555"; rule <- "#BDBDBD"

# 1. Growth by firm-size group, both dependent variables
d <- read.csv("data/es_analysis.csv")
d$size <- factor(d$size, levels = c("Small", "Medium", "Large"))
png("output/slides/growth_by_size.png", width = 1300, height = 910, res = 200, bg = bg)
par(mfrow = c(1, 2), mar = c(2.8, 3.6, 3.2, 0.6), family = "Helvetica", col.axis = mid,
    col.lab = ink, fg = mid, cex.axis = 1.15, cex.lab = 1.2, las = 1)
for (y in c("sales_growth", "emp_growth")) {
  boxplot(d[[y]] ~ d$size, data = d, col = "#D9D9D9", border = ink, xlab = "", ylab = "",
          outpch = 16, outcol = "#8C8C8C", outcex = 0.7, frame = FALSE, boxwex = 0.55,
          medlwd = 3, whisklty = 1, staplelwd = 1, xaxt = "n")
  # labels drawn separately: R drops axis labels that would touch at this size
  mtext(levels(d$size), side = 1, at = 1:3, line = 1, col = mid, cex = 1.05)
  abline(h = 0, col = rule, lty = 2)
  title(main = if (y == "sales_growth") "Real sales growth (%)" else "Employment growth (%)",
        font.main = 1, cex.main = 1.3, col.main = ink, adj = 0, line = 1.2)
}
invisible(dev.off())

# 2. Coefficient plot, Model 2, both scenarios, 95% CI from country-clustered SEs
lab <- c(capacity_util = "Capacity utilization", outages = "Outages", exporter = "Exporter",
         website = "Website", foreign_own = "Foreign ownership", firm_age = "Firm age",
         female_manager = "Woman top manager")
get <- function(y) {
  x <- read.csv(file.path("output", y, "tables", "coefficients_model1_model2.csv"))
  x <- x[x$model == "Model 2" & x$term %in% names(lab), ]
  x[match(names(lab), x$term), ]
}
s1 <- get("sales_growth"); s2 <- get("emp_growth")
k <- length(lab); ypos <- k:1

png("output/slides/coefficients_model2.png", width = 1500, height = 1026, res = 200, bg = bg)
par(mar = c(4.2, 11.5, 2.6, 1.2), family = "Helvetica", col.axis = mid, fg = mid,
    cex.axis = 1.15, las = 1)
xl <- range(c(s1$ci_low_cluster, s1$ci_high_cluster, s2$ci_low_cluster, s2$ci_high_cluster))
plot(NA, xlim = xl, ylim = c(0.5, k + 1.1), yaxt = "n", xlab = "", ylab = "", frame = FALSE)
abline(h = ypos, col = "#E3E3E3")
segments(0, 0.5, 0, k + 0.5, col = mid, lty = 2)  # stops below the legend
off <- 0.17
segments(s1$ci_low_cluster, ypos + off, s1$ci_high_cluster, ypos + off, col = ink, lwd = 2.5)
points(s1$estimate, ypos + off, pch = 16, cex = 1.7, col = ink)
segments(s2$ci_low_cluster, ypos - off, s2$ci_high_cluster, ypos - off, col = "#7A7A7A", lwd = 2.5)
points(s2$estimate, ypos - off, pch = 21, cex = 1.7, col = ink, bg = bg, lwd = 2)
axis(2, at = ypos, labels = lab, tick = FALSE, col.axis = ink, cex.axis = 1.2)
mtext("Coefficient and 95% confidence interval (country-clustered SEs)", side = 1,
      line = 2.8, col = mid, cex = 1.1)
legend("topright", horiz = TRUE, bty = "n",
       legend = c("Sales growth (S1)", "Employment growth (S2)"), pch = c(16, 21),
       pt.bg = bg, pt.cex = 1.5, col = ink, text.col = ink, cex = 1.1)
invisible(dev.off())
