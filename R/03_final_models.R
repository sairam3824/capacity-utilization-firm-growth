# 03_final_models.R
# Final estimates for the report, covering the five required parts of the guidelines:
#   1. Simple linear regression (Model 1)       4. Diagnostics and corrective measures
#   2. Multiple regression and specification    5. Hypothesis tests, p-values and CIs
#   3. Dummy variables                          + robustness checks
# Usage:    Rscript R/03_final_models.R [sales_growth | emp_growth]   (default: sales_growth)
#           Scenario 1: Y = real annual sales growth (PERF1)
#           Scenario 2: Y = annual employment growth (PERF2), same explanatory variables
# Requires: data/es_analysis.csv (from 01_prepare_data.R), packages lmtest, sandwich, broom.
# Writes:   output/<Y>/final_results.txt (via sink), output/<Y>/tables/*.csv, output/<Y>/figures/*.png

library(lmtest)
library(sandwich)
library(broom)

args <- commandArgs(trailingOnly = TRUE)
yvar <- if (length(args) > 0) args[1] else "sales_growth"
ylabels <- c(sales_growth = "Real annual sales growth (%)", emp_growth = "Annual employment growth (%)")
stopifnot(yvar %in% names(ylabels))
ylab <- ylabels[[yvar]]
other_y <- setdiff(names(ylabels), yvar)   # used as the alternative Y in the robustness checks
outdir <- file.path("output", yvar)

dir.create(file.path(outdir, "tables"), showWarnings = FALSE, recursive = TRUE)
dir.create(file.path(outdir, "figures"), showWarnings = FALSE, recursive = TRUE)
sink(file.path(outdir, "final_results.txt"), split = TRUE)
cat("Dependent variable (Y):", ylab, "[", yvar, "]\n")

# ---------------------------------------------------------------------------
# Data
# ---------------------------------------------------------------------------
d <- read.csv("data/es_analysis.csv")
xvars <- c("capacity_util", "outages", "exporter", "website",
           "foreign_own", "firm_age", "female_manager")
d <- na.omit(d[, c("REF_AREA", "REF_AREA_LABEL", "size", "region", "income_group",
                   yvar, xvars)])
rownames(d) <- NULL  # bptest() matches rows by name, so drop the gaps left by na.omit

# Base categories: Small firms, Europe & Central Asia (largest region), Low income
d$size   <- factor(d$size, levels = c("Small", "Medium", "Large"))
d$region <- factor(d$region,
                   levels = c("Europe & Central Asia", "East Asia & Pacific",
                              "Latin America & Caribbean",
                              "Middle East, North Africa, Afghanistan & Pakistan",
                              "North America", "South Asia", "Sub-Saharan Africa"),
                   labels = c("ECA", "EAP", "LAC", "MENAAP", "NAM", "SAS", "SSA"))
d$income_group <- factor(d$income_group,
                         levels = c("Low income", "Lower middle income",
                                    "Upper middle income", "High income"),
                         labels = c("Low", "LowerMiddle", "UpperMiddle", "High"))

cat("Estimation sample:", nrow(d), "observations from",
    length(unique(d$REF_AREA)), "countries\n")

# Descriptive statistics
desc <- t(sapply(d[, c(yvar, xvars)], function(x)
  c(n = length(x), mean = mean(x), sd = sd(x), min = min(x),
    median = median(x), max = max(x))))
cat("\n== Descriptive statistics ==\n"); print(round(desc, 2))
write.csv(round(desc, 3), file.path(outdir, "tables", "descriptive_stats.csv"))

dummy_counts <- rbind(
  data.frame(variable = "size",   level = names(table(d$size)),   n = as.vector(table(d$size))),
  data.frame(variable = "region", level = names(table(d$region)), n = as.vector(table(d$region))),
  data.frame(variable = "income_group", level = names(table(d$income_group)),
             n = as.vector(table(d$income_group))))
cat("\n== Dummy category counts ==\n"); print(dummy_counts, row.names = FALSE)
write.csv(dummy_counts, file.path(outdir, "tables", "dummy_counts.csv"), row.names = FALSE)

cat("\n== Correlation matrix ==\n")
corr <- cor(d[, c(yvar, xvars)])
print(round(corr, 2))
write.csv(round(corr, 3), file.path(outdir, "tables", "correlation_matrix.csv"))

# Helper: coefficient table with classical, HC1 and country-clustered SEs
coef_table <- function(m, model_name) {
  V_hc1 <- vcovHC(m, type = "HC1")
  V_cl  <- vcovCL(m, cluster = ~ REF_AREA, type = "HC1")
  ols <- tidy(m, conf.int = TRUE)
  cl  <- coeftest(m, vcov = V_cl)
  ci_cl <- coefci(m, vcov = V_cl)
  data.frame(model = model_name, term = ols$term,
             estimate = ols$estimate,
             se_ols = ols$std.error, t_ols = ols$statistic, p_ols = ols$p.value,
             ci_low_ols = ols$conf.low, ci_high_ols = ols$conf.high,
             se_hc1 = sqrt(diag(V_hc1)),
             p_hc1 = coeftest(m, vcov = V_hc1)[, 4],
             se_cluster = cl[, 2], t_cluster = cl[, 3], p_cluster = cl[, 4],
             ci_low_cluster = ci_cl[, 1], ci_high_cluster = ci_cl[, 2],
             row.names = NULL)
}

fit_stats <- function(m, model_name) {
  s <- summary(m)
  data.frame(model = model_name, n = nobs(m), k = length(coef(m)) - 1,
             r2 = s$r.squared, adj_r2 = s$adj.r.squared, sigma = s$sigma,
             F = s$fstatistic[1],
             F_p = pf(s$fstatistic[1], s$fstatistic[2], s$fstatistic[3], lower.tail = FALSE),
             AIC = AIC(m), BIC = BIC(m), row.names = NULL)
}

# ---------------------------------------------------------------------------
# Part 1: Simple linear regression (Model 1)
# PRF: E[Y | CapacityUtil] = b0 + b1 * CapacityUtil
# ---------------------------------------------------------------------------
# Keep the expanded formula in the call so printed output shows the actual Y
fit_lm <- function(f) { m <- lm(f, data = d); m$call$formula <- f; m }
m1 <- fit_lm(as.formula(paste(yvar, "~ capacity_util")))
cat("\n\n######## PART 1: MODEL 1 (simple OLS) ########\n")
print(summary(m1))
cat("\n95% confidence intervals\n"); print(confint(m1))
cat("\nModel 1 with country-clustered SEs\n")
print(coeftest(m1, vcov = vcovCL(m1, cluster = ~ REF_AREA, type = "HC1")))

# ---------------------------------------------------------------------------
# Part 2: Multiple regression and model specification
# Nested specifications; Model 2 (final) adds region and income dummies to
# control for omitted country-level factors.
# ---------------------------------------------------------------------------
f_a <- as.formula(paste(yvar, "~ capacity_util + outages + exporter + website +
  foreign_own + firm_age + female_manager"))
m2a <- fit_lm(f_a)                                   # firm characteristics only
m2b <- update(m2a, . ~ . + size)                           # + firm-size dummies
m2c <- update(m2b, . ~ . + region)                         # + region dummies
m2  <- update(m2c, . ~ . + income_group)                   # + income dummies = Model 2

cat("\n\n######## PART 2: MULTIPLE REGRESSION AND SPECIFICATION ########\n")
cat("\n-- Model 2 (final): firm characteristics + size + region + income dummies --\n")
print(summary(m2))
cat("\n95% confidence intervals (Model 2)\n"); print(confint(m2))

spec <- rbind(fit_stats(m1,  "M1: CapacityUtil only"),
              fit_stats(m2a, "M2a: + firm characteristics"),
              fit_stats(m2b, "M2b: + size dummies"),
              fit_stats(m2c, "M2c: + region dummies"),
              fit_stats(m2,  "M2: + income dummies (final)"))
cat("\n-- Specification comparison --\n"); print(spec, digits = 4, row.names = FALSE)
write.csv(spec, file.path(outdir, "tables", "model_fit_comparison.csv"), row.names = FALSE)

cat("\n-- Nested F-tests (each model vs the one before) --\n")
nested <- anova(m1, m2a, m2b, m2c, m2)
print(nested)

cat("\n-- Ramsey RESET test (functional form / omitted variables) --\n")
reset <- rbind(
  data.frame(model = "M1", tidy(resettest(m1, power = 2:3, type = "fitted"))),
  data.frame(model = "M2", tidy(resettest(m2, power = 2:3, type = "fitted"))))
print(reset)

# How the CapacityUtil coefficient moves as controls are added (specification bias)
cu_path <- do.call(rbind, lapply(list(M1 = m1, M2a = m2a, M2b = m2b, M2c = m2c, M2 = m2),
  function(m) coef(summary(m))["capacity_util", ]))
cat("\n-- Capacity utilization coefficient across specifications --\n")
print(round(cu_path, 4))

coefs <- rbind(coef_table(m1, "Model 1"), coef_table(m2, "Model 2"))
write.csv(coefs, file.path(outdir, "tables", "coefficients_model1_model2.csv"), row.names = FALSE)
write.csv(rbind(coef_table(m2a, "M2a"), coef_table(m2b, "M2b"), coef_table(m2c, "M2c")),
          file.path(outdir, "tables", "coefficients_intermediate_specs.csv"), row.names = FALSE)

# ---------------------------------------------------------------------------
# Part 3: Dummy variables (joint significance with classical and clustered F)
# ---------------------------------------------------------------------------
cat("\n\n######## PART 3: DUMMY VARIABLES ########\n")
V2_cl <- vcovCL(m2, cluster = ~ REF_AREA, type = "HC1")
joint_test <- function(drop, label) {
  m_r <- update(m2, as.formula(paste(". ~ . -", drop)))
  a <- anova(m_r, m2)
  w <- waldtest(m_r, m2, vcov = V2_cl, test = "F")
  data.frame(test = label, df = a$Df[2],
             F = a$F[2], p = a$`Pr(>F)`[2],
             F_cluster = w$F[2], p_cluster = w$`Pr(>F)`[2])
}
dummy_tests <- rbind(joint_test("size", "Size dummies (Medium, Large) = 0"),
                     joint_test("region", "Region dummies = 0"),
                     joint_test("income_group", "Income-group dummies = 0"))
print(dummy_tests, digits = 4, row.names = FALSE)
write.csv(dummy_tests, file.path(outdir, "tables", "dummy_joint_tests.csv"), row.names = FALSE)

# ---------------------------------------------------------------------------
# Part 4: Diagnostics on Model 2 and corrective measures
# ---------------------------------------------------------------------------
cat("\n\n######## PART 4: DIAGNOSTICS (Model 2) ########\n")
dw <- dwtest(m2)
bp <- bptest(m2)
white_special <- bptest(m2, ~ fitted(m2) + I(fitted(m2)^2))
white_full <- bptest(m2, ~ (capacity_util + outages + exporter + website + foreign_own +
                              firm_age + female_manager)^2 +
                       I(capacity_util^2) + I(outages^2) + I(exporter^2) + I(website^2) +
                       I(foreign_own^2) + I(firm_age^2) + I(female_manager^2) +
                       size + region + income_group, data = d)
res <- residuals(m2); n <- length(res)
skew <- mean((res - mean(res))^3) / sd(res)^3 * ((n - 1) / n)^1.5
kurt <- mean((res - mean(res))^4) / (mean((res - mean(res))^2))^2
jb <- n / 6 * (skew^2 + (kurt - 3)^2 / 4)
sw <- shapiro.test(res)

diag_tab <- data.frame(
  test = c("Durbin-Watson (autocorrelation)", "Breusch-Pagan (heteroscedasticity)",
           "White, special form (fitted, fitted^2)",
           "White, full (levels, squares, cross-products)",
           "Jarque-Bera (normality of residuals)", "Shapiro-Wilk (normality of residuals)"),
  statistic = c(dw$statistic, bp$statistic, white_special$statistic, white_full$statistic,
                jb, sw$statistic),
  df = c(NA, bp$parameter, white_special$parameter, white_full$parameter, 2, NA),
  p_value = c(dw$p.value, bp$p.value, white_special$p.value, white_full$p.value,
              pchisq(jb, 2, lower.tail = FALSE), sw$p.value))
print(diag_tab, digits = 4, row.names = FALSE)
cat(sprintf("Residual skewness = %.3f, kurtosis = %.3f\n", skew, kurt))
write.csv(diag_tab, file.path(outdir, "tables", "diagnostic_tests.csv"), row.names = FALSE)

# Durbin-Watson on the simple model as well (required for both models)
cat("\nDurbin-Watson, Model 1:\n"); print(dwtest(m1))
cat("Breusch-Pagan, Model 1:\n");   print(bptest(m1))

# VIF computed by hand: VIF_j = 1 / (1 - R^2_j)
X <- model.matrix(m2)[, -1]
vif <- sapply(colnames(X), function(v)
  1 / (1 - summary(lm(X[, v] ~ X[, colnames(X) != v]))$r.squared))
cat("\n-- VIF (Model 2) --\n"); print(round(vif, 2))
write.csv(data.frame(term = names(vif), vif = round(vif, 3)),
          file.path(outdir, "tables", "vif_model2.csv"), row.names = FALSE)

# Influential observations
stud <- rstudent(m2); cook <- cooks.distance(m2)
infl <- d[abs(stud) > 3 | cook > 4 / n, c("REF_AREA_LABEL", "size", yvar)]
infl$stud_resid <- round(stud[abs(stud) > 3 | cook > 4 / n], 2)
infl$cooks_d <- round(cook[abs(stud) > 3 | cook > 4 / n], 4)
cat("\n-- Influential observations (|studentized residual| > 3 or Cook's D > 4/n) --\n")
print(infl[order(-abs(infl$stud_resid)), ], row.names = FALSE)
write.csv(infl, file.path(outdir, "tables", "influential_obs_model2.csv"), row.names = FALSE)

cat("\n-- Corrective measure 1: heteroscedasticity-robust (HC1) SEs --\n")
print(coeftest(m2, vcov = vcovHC(m2, type = "HC1")))
cat("\n-- Corrective measure 2: SEs clustered by country (handles within-country correlation",
    "behind the low Durbin-Watson statistic, plus heteroscedasticity) --\n")
print(coeftest(m2, vcov = V2_cl))

png(file.path(outdir, "figures", "model2_residuals_vs_fitted.png"), width = 1600, height = 1200, res = 200)
plot(fitted(m2), res, pch = 16, col = "#00000066", xlab = paste("Fitted", tolower(ylab)),
     ylab = "Residual", main = "Model 2: residuals vs fitted")
abline(h = 0, lty = 2)
invisible(dev.off())
png(file.path(outdir, "figures", "model2_qq_plot.png"), width = 1600, height = 1200, res = 200)
qqnorm(res, pch = 16, col = "#00000066", main = "Model 2: normal Q-Q plot of residuals")
qqline(res)
invisible(dev.off())
png(file.path(outdir, "figures", "model1_scatter.png"), width = 1600, height = 1200, res = 200)
plot(d$capacity_util, d[[yvar]], pch = 16, col = "#00000066",
     xlab = "Capacity utilization (%)", ylab = ylab,
     main = paste("Model 1:", sub(" \\(%\\)", "", tolower(ylab)), "vs capacity utilization"))
abline(m1, lwd = 2)
invisible(dev.off())

# ---------------------------------------------------------------------------
# Part 5: Hypothesis tests (Model 2, inference with country-clustered SEs)
# H0: beta_j = 0  vs  H1: beta_j != 0 (two-sided); one-sided p in the expected direction
# ---------------------------------------------------------------------------
cat("\n\n######## PART 5: HYPOTHESIS TESTS (Model 2, clustered SEs) ########\n")
expected <- c(capacity_util = "+", outages = "-", exporter = "+", website = "+",
              foreign_own = "+", firm_age = "-", female_manager = "?")
cl <- coeftest(m2, vcov = V2_cl); ci <- coefci(m2, vcov = V2_cl)
df_res <- df.residual(m2)
hyp <- data.frame(variable = names(expected), expected_sign = expected,
                  H0 = paste0("b(", names(expected), ") = 0"),
                  H1 = ifelse(expected == "?", paste0("b(", names(expected), ") != 0"),
                              paste0("b(", names(expected), ") ", ifelse(expected == "+", "> 0", "< 0"))),
                  estimate = cl[names(expected), 1], se_cluster = cl[names(expected), 2],
                  t = cl[names(expected), 3], p_two_sided = cl[names(expected), 4],
                  ci_low = ci[names(expected), 1], ci_high = ci[names(expected), 2],
                  row.names = NULL)
hyp$p_one_sided <- ifelse(hyp$expected_sign == "+", pt(hyp$t, df_res, lower.tail = FALSE),
                   ifelse(hyp$expected_sign == "-", pt(hyp$t, df_res), NA))
hyp$decision_5pct <- ifelse(ifelse(is.na(hyp$p_one_sided), hyp$p_two_sided, hyp$p_one_sided) < 0.05,
                            "Reject H0", "Do not reject H0")
print(hyp, digits = 3, row.names = FALSE)
write.csv(hyp, file.path(outdir, "tables", "hypothesis_tests_model2.csv"), row.names = FALSE)

s2 <- summary(m2)
overall <- rbind(
  data.frame(test = "Overall F, Model 1 (all slopes = 0)",
             F = summary(m1)$fstatistic[1], df1 = 1, df2 = df.residual(m1),
             p = pf(summary(m1)$fstatistic[1], 1, df.residual(m1), lower.tail = FALSE)),
  data.frame(test = "Overall F, Model 2 (all slopes = 0)",
             F = s2$fstatistic[1], df1 = s2$fstatistic[2], df2 = s2$fstatistic[3],
             p = pf(s2$fstatistic[1], s2$fstatistic[2], s2$fstatistic[3], lower.tail = FALSE)),
  {w <- waldtest(m2, vcov = V2_cl, test = "F")
   data.frame(test = "Overall F, Model 2, clustered (all slopes = 0)",
              F = w$F[2], df1 = abs(w$Df[2]), df2 = w$Res.Df[1], p = w$`Pr(>F)`[2])},
  {w <- waldtest(m2, . ~ . - capacity_util - outages, vcov = V2_cl, test = "F")
   data.frame(test = "Capacity utilization and outages jointly = 0 (clustered)",
              F = w$F[2], df1 = abs(w$Df[2]), df2 = w$Res.Df[1], p = w$`Pr(>F)`[2])},
  {w <- waldtest(m2, . ~ . - website - exporter - foreign_own, vcov = V2_cl, test = "F")
   data.frame(test = "Website, exporter and foreign ownership jointly = 0 (clustered)",
              F = w$F[2], df1 = abs(w$Df[2]), df2 = w$Res.Df[1], p = w$`Pr(>F)`[2])})
rownames(overall) <- NULL
cat("\n-- F-tests --\n"); print(overall, digits = 4)
write.csv(overall, file.path(outdir, "tables", "f_tests.csv"), row.names = FALSE)

# ---------------------------------------------------------------------------
# Robustness checks on Model 2
# ---------------------------------------------------------------------------
cat("\n\n######## ROBUSTNESS CHECKS ########\n")
full <- read.csv("data/es_analysis.csv")
d$elec_constraint <- full$elec_constraint[match(paste(d$REF_AREA, d$size),
                                                paste(full$REF_AREA, full$size))]
d[[other_y]] <- full[[other_y]][match(paste(d$REF_AREA, d$size),
                                      paste(full$REF_AREA, full$size))]

r_elec  <- update(m2, . ~ . - outages + elec_constraint)
r_sq    <- update(m2, . ~ . + I(capacity_util^2))
r_trim  <- update(m2, subset = abs(rstudent(m2)) <= 3)
r_alt_y <- update(m2, as.formula(paste(other_y, "~ .")), data = d[!is.na(d[[other_y]]), ])

robust_models <- list("Model 2 (baseline)" = m2,
                      "Electricity constraint (IN12) instead of outages" = r_elec,
                      "Adds capacity utilization squared" = r_sq,
                      "Drops outliers (|stud. resid| > 3)" = r_trim,
                      r_alt_y)
names(robust_models)[5] <- paste(ylabels[[other_y]], "as Y")
keep <- c("capacity_util", "I(capacity_util^2)", "outages", "elec_constraint", "exporter",
          "website", "foreign_own", "firm_age", "female_manager")
rob <- do.call(rbind, lapply(names(robust_models), function(nm) {
  m <- robust_models[[nm]]
  ct <- coeftest(m, vcov = vcovCL(m, cluster = ~ REF_AREA, type = "HC1"))
  k <- intersect(keep, rownames(ct))
  data.frame(check = nm, term = k, estimate = ct[k, 1], se_cluster = ct[k, 2],
             p_cluster = ct[k, 4], n = nobs(m), adj_r2 = summary(m)$adj.r.squared,
             row.names = NULL)
}))
print(rob, digits = 3, row.names = FALSE)
write.csv(rob, file.path(outdir, "tables", "robustness_checks.csv"), row.names = FALSE)

cat("\nSession info:\n"); print(sessionInfo()[c("R.version")]$R.version$version.string)
sink()
