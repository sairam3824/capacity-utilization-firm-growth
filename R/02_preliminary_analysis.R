# 02_preliminary_analysis.R
# Preliminary estimates for the Oct 21 visual abstract.
# Requires: data/es_analysis.csv (from 01_prepare_data.R), packages lmtest, sandwich.

library(lmtest)
library(sandwich)

d <- read.csv("data/es_analysis.csv")
d$size <- factor(d$size, levels = c("Small", "Medium", "Large"))
d <- na.omit(d[, c("REF_AREA", "size", "sales_growth", "capacity_util", "outages",
                   "exporter", "website", "foreign_own", "firm_age",
                   "female_manager", "finance_constraint")])
rownames(d) <- NULL  # bptest() matches rows by name, so drop the gaps left by na.omit

cat("\n== Descriptive statistics ==\n")
print(summary(d[, -(1:2)]))

# Model 1: simple regression (PRF: E[Y|X] = b0 + b1 * capacity_util)
m1 <- lm(sales_growth ~ capacity_util, data = d)

# Model 2: multivariate with firm-size dummies (Small = base)
m2 <- lm(sales_growth ~ capacity_util + outages + exporter + website +
           foreign_own + firm_age + female_manager + size, data = d)

cat("\n== Model 1: simple OLS ==\n");        print(summary(m1))
cat("\n== Model 2: multivariate OLS ==\n");  print(summary(m2))
cat("\n== 95% confidence intervals (Model 2) ==\n"); print(confint(m2))

# Diagnostics
cat("\n== Durbin-Watson ==\n");    print(dwtest(m2))
cat("\n== Breusch-Pagan ==\n");    print(bptest(m2))
cat("\n== White test (BP with squares) ==\n")
print(bptest(m2, ~ fitted(m2) + I(fitted(m2)^2)))

# VIF computed by hand: VIF_j = 1 / (1 - R^2_j)
X <- model.matrix(m2)[, -1]
vif <- sapply(colnames(X), function(v)
  1 / (1 - summary(lm(X[, v] ~ X[, colnames(X) != v]))$r.squared))
cat("\n== VIF ==\n"); print(round(vif, 2))

# Corrective measure: heteroscedasticity-robust (HC1) standard errors
cat("\n== Model 2 with robust (HC1) SEs ==\n")
print(coeftest(m2, vcov = vcovHC(m2, type = "HC1")))

# Joint significance of size dummies (F-test, restricted vs unrestricted)
m2r <- update(m2, . ~ . - size)
cat("\n== F-test: size dummies jointly zero ==\n"); print(anova(m2r, m2))
