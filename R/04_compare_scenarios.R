# 04_compare_scenarios.R
# Side-by-side comparison of Scenario 1 (Y = sales growth) and Scenario 2 (Y = employment
# growth), same explanatory variables. Run 03_final_models.R for both Ys first.
# Writes: output/comparison/*.csv

dir.create("output/comparison", showWarnings = FALSE, recursive = TRUE)
scen <- c(sales_growth = "S1: Sales growth", emp_growth = "S2: Employment growth")

stars <- function(p) ifelse(p < 0.01, "***", ifelse(p < 0.05, "**", ifelse(p < 0.1, "*", "")))

# Coefficients (country-clustered SEs) for Model 1 and Model 2 in both scenarios
coefs <- do.call(rbind, lapply(names(scen), function(y) {
  x <- read.csv(file.path("output", y, "tables", "coefficients_model1_model2.csv"))
  data.frame(scenario = scen[[y]], x[, c("model", "term", "estimate", "se_cluster", "p_cluster")])
}))
coefs$cell <- sprintf("%.3f%s (%.3f)", coefs$estimate, stars(coefs$p_cluster), coefs$se_cluster)
coefs$col <- paste(coefs$scenario, coefs$model, sep = " | ")
terms <- unique(coefs$term[coefs$model == "Model 2"])
cols <- unique(coefs$col)
wide <- data.frame(term = terms)
for (cc in cols) wide[[cc]] <- coefs$cell[coefs$col == cc][match(terms, coefs$term[coefs$col == cc])]
wide[is.na(wide)] <- ""

fit <- do.call(rbind, lapply(names(scen), function(y) {
  x <- read.csv(file.path("output", y, "tables", "model_fit_comparison.csv"))
  x <- x[x$model %in% c("M1: CapacityUtil only", "M2: + income dummies (final)"), ]
  data.frame(scenario = scen[[y]], model = c("Model 1", "Model 2"), x[, -1])
}))
fit_rows <- data.frame(term = c("n", "R-squared", "Adjusted R-squared", "F-statistic (p)"))
for (i in seq_len(nrow(fit))) {
  fit_rows[[paste(fit$scenario[i], fit$model[i], sep = " | ")]] <-
    c(fit$n[i], sprintf("%.3f", fit$r2[i]), sprintf("%.3f", fit$adj_r2[i]),
      sprintf("%.2f (%.4f)", fit$F[i], fit$F_p[i]))
}
regtab <- rbind(wide, fit_rows)
cat("== Regression table: estimate, significance, (country-clustered SE) ==\n")
print(regtab, row.names = FALSE)
write.csv(regtab, "output/comparison/regression_table_both_scenarios.csv", row.names = FALSE)

# Diagnostics and joint tests side by side
diag <- merge(
  setNames(read.csv("output/sales_growth/tables/diagnostic_tests.csv")[, c("test", "statistic", "p_value")],
           c("test", "S1_statistic", "S1_p")),
  setNames(read.csv("output/emp_growth/tables/diagnostic_tests.csv")[, c("test", "statistic", "p_value")],
           c("test", "S2_statistic", "S2_p")), sort = FALSE)
joint <- merge(
  setNames(rbind(read.csv("output/sales_growth/tables/dummy_joint_tests.csv")[, c("test", "F", "p_cluster")],
                 setNames(read.csv("output/sales_growth/tables/f_tests.csv")[, c("test", "F", "p")],
                          c("test", "F", "p_cluster"))), c("test", "S1_F", "S1_p")),
  setNames(rbind(read.csv("output/emp_growth/tables/dummy_joint_tests.csv")[, c("test", "F", "p_cluster")],
                 setNames(read.csv("output/emp_growth/tables/f_tests.csv")[, c("test", "F", "p")],
                          c("test", "F", "p_cluster"))), c("test", "S2_F", "S2_p")), sort = FALSE)
cat("\n== Diagnostics, Model 2 ==\n"); print(diag, digits = 4, row.names = FALSE)
cat("\n== Joint tests, Model 2 (dummy tests: clustered p; F-tests as labelled) ==\n")
print(joint, digits = 4, row.names = FALSE)
write.csv(diag, "output/comparison/diagnostics_both_scenarios.csv", row.names = FALSE)
write.csv(joint, "output/comparison/joint_tests_both_scenarios.csv", row.names = FALSE)

# Hypothesis-test decisions side by side
hyp <- merge(
  setNames(read.csv("output/sales_growth/tables/hypothesis_tests_model2.csv")[,
           c("variable", "expected_sign", "estimate", "p_one_sided", "p_two_sided", "decision_5pct")],
           c("variable", "expected_sign", "S1_estimate", "S1_p_one_sided", "S1_p_two_sided", "S1_decision")),
  setNames(read.csv("output/emp_growth/tables/hypothesis_tests_model2.csv")[,
           c("variable", "estimate", "p_one_sided", "p_two_sided", "decision_5pct")],
           c("variable", "S2_estimate", "S2_p_one_sided", "S2_p_two_sided", "S2_decision")), sort = FALSE)
cat("\n== Hypothesis tests, Model 2 (clustered SEs) ==\n"); print(hyp, digits = 3, row.names = FALSE)
write.csv(hyp, "output/comparison/hypothesis_tests_both_scenarios.csv", row.names = FALSE)
