# Final Results: Capacity Utilization, Electricity and Firm Growth

Scenario 1 (Y = real annual sales growth). Produced by `Rscript R/03_final_models.R sales_growth`.
Full R output (for the appendix): `output/sales_growth/final_results.txt`.
Tables: `output/sales_growth/tables/*.csv`. Figures: `output/sales_growth/figures/*.png`.
Scenario 2 (Y = employment growth) is in `output/emp_growth/`; the side-by-side comparison is in `output/comparison/`.

**Sample:** 457 country × firm-size observations from 174 countries (latest survey per country, 2009–2026).
Capacity utilization is reported for manufacturing firms, so 12 observations without it are dropped.

## 1. Model 1: simple linear regression

PRF: E[SalesGrowth | CapacityUtil] = β₀ + β₁·CapacityUtil, and the estimated SRF:

SalesGrowth^ = 8.42 − 0.026·CapacityUtil  (SEs 3.67 and 0.048, n = 457)

- β₁ = −0.026 (t = −0.54, p = 0.59; 95% CI −0.120 to 0.068). A 10-point rise in capacity utilization goes with 0.26 points *lower* sales growth, but this is indistinguishable from zero.
- R² = 0.0006: capacity utilization alone explains almost none of the variation in sales growth. Overall F = 0.29 (p = 0.59).
- Country-clustered SEs give the same conclusion (p = 0.70).

## 2. Model 2: multiple regression and specification

SalesGrowth = β₀ + β₁CapacityUtil + β₂Outages + β₃Exporter + β₄Website + β₅ForeignOwn + β₆FirmAge + β₇WomanManager
+ δ₁Medium + δ₂Large + Σγ·Region + Σθ·IncomeGroup + u

Base categories: Small firms, Europe & Central Asia, Low income.

| Coefficient | Estimate | OLS p | Clustered SE | Clustered p |
|---|---:|---:|---:|---:|
| Capacity utilization | −0.043 | 0.394 | 0.075 | 0.563 |
| Outages | −0.017 | 0.445 | 0.031 | 0.587 |
| Exporter | 0.001 | 0.983 | 0.046 | 0.985 |
| Website | 0.064 | 0.026 | 0.032 | **0.046** |
| Foreign ownership | 0.102 | 0.014 | 0.064 | 0.112 |
| Firm age | −0.256 | <0.001 | 0.084 | **0.002** |
| Woman top manager | 0.067 | 0.186 | 0.067 | 0.319 |

R² = 0.093, adjusted R² = 0.056, overall F(18, 438) = 2.51 (p < 0.001).

**Partial coefficients, holding everything else constant:**
- A 10-point higher share of firms with a website goes with 0.64 points faster annual sales growth.
- Each extra year of average firm age goes with 0.26 points slower growth: younger firm populations grow faster.
- A 10-point higher share of foreign-owned firms goes with 1.0 point faster growth. This is significant with OLS SEs (p = 0.014), only at 10% with HC1 SEs, and not with clustered SEs.

**Specification comparison** (`model_fit_comparison.csv`):

| Model | R² | Adj. R² | Nested F-test vs previous |
|---|---:|---:|---|
| M1: CapacityUtil only | 0.001 | −0.002 | — |
| M2a: + firm characteristics | 0.059 | 0.044 | F = 4.68, p < 0.001 |
| M2b: + size dummies | 0.059 | 0.040 | F = 0.02, p = 0.98 |
| M2c: + region dummies | 0.077 | 0.045 | F = 1.43, p = 0.20 |
| **M2: + income dummies (final)** | **0.093** | **0.056** | F = 2.73, p = 0.043 |

- The final model has the highest adjusted R². The Ramsey RESET test does not reject the functional form (p = 0.72).
- Adding the region and income controls moves the capacity-utilization coefficient from −0.026 to −0.043 and the firm-age coefficient from −0.20 to −0.26. These shifts are evidence of mild omitted-variable bias in the smaller models.
- The exporter coefficient falls to almost zero once country-level income is controlled for.

## 3. Dummy variables

- **Firm size:** Medium (+0.27) and Large (+0.61) firms do not grow differently from Small firms. Jointly F = 0.07, p = 0.94.
- **Region (vs Europe & Central Asia):** South Asia (+7.1 points, clustered p = 0.013) grows faster. Sub-Saharan Africa (+5.1) and Latin America (+3.4) are significant with OLS/HC1 SEs. Jointly F = 1.97, p = 0.069 (clustered p = 0.30).
- **Income group (vs Low income):** growth premiums rise with income: Lower-middle +3.2, Upper-middle +5.4, High +6.5. Jointly F = 2.73, p = 0.043, but this is not significant with clustered SEs (p = 0.40).

## 4. Diagnostics and corrective measures (Model 2)

| Test | Statistic | p-value | Verdict |
|---|---:|---:|---|
| Durbin-Watson | 1.11 | <0.001 | Positive correlation between neighbouring observations |
| Breusch-Pagan | 48.5 (df 18) | <0.001 | Heteroscedasticity |
| White, full | 125.0 (df 46) | <0.001 | Heteroscedasticity |
| White, special form | 1.27 (df 2) | 0.53 | No variance pattern in fitted values |
| Jarque-Bera | 25.3 | <0.001 | Residuals not normal (kurtosis 4.1) |
| Max VIF | 7.06 (High income) | — | Below 10. All firm variables are below 2.8 |

- **Durbin-Watson:** the data are cross-sectional, but they are sorted by country. Small, Medium and Large firms in the same country share shocks, so a low DW reflects *within-country correlation*, not time-series autocorrelation.
- **Corrective measures:**
  1. Heteroscedasticity-robust (HC1) standard errors.
  2. Standard errors clustered by country, which corrects for both heteroscedasticity and within-country correlation. These are our preferred SEs.
  3. An outlier check. Five observations have |studentized residual| > 3 (South Sudan Small and Medium, Timor-Leste Small, Tonga Small, South Africa Small); dropping them does not change the conclusions.
- **Normality:** with n = 457, the non-normal residuals do not invalidate t- and F-tests (central limit theorem).

## 5. Hypothesis tests (Model 2, country-clustered SEs, 5% level)

| Variable | H₀ | H₁ | t | p (one-sided) | Decision |
|---|---|---|---:|---:|---|
| Capacity utilization | β₁ = 0 | β₁ > 0 | −0.58 | 0.72 | Do not reject |
| Outages | β₂ = 0 | β₂ < 0 | −0.54 | 0.29 | Do not reject |
| Exporter | β₃ = 0 | β₃ > 0 | 0.02 | 0.49 | Do not reject |
| Website | β₄ = 0 | β₄ > 0 | 2.00 | 0.023 | **Reject** |
| Foreign ownership | β₅ = 0 | β₅ > 0 | 1.59 | 0.056 | Do not reject (reject at 10%) |
| Firm age | β₆ = 0 | β₆ < 0 | −3.05 | 0.001 | **Reject** |
| Woman top manager | β₇ = 0 | β₇ ≠ 0 | 1.00 | 0.32 (two-sided) | Do not reject |

95% confidence intervals with clustered SEs are in `hypothesis_tests_model2.csv`.

**F-tests** (`f_tests.csv`):
- **Overall significance:** F = 2.51, p < 0.001 (clustered F = 2.17, p = 0.004). The model has explanatory power.
- **Capacity utilization and outages jointly = 0:** F = 0.29, p = 0.75. Our two headline variables do not explain sales growth.
- **Website, exporter and foreign ownership jointly = 0:** F = 3.64, p = 0.013. Global and digital integration matters jointly.

## Robustness checks (`robustness_checks.csv`)

| Check | Result |
|---|---|
| Electricity constraint (IN12) instead of outages | Coefficient ≈ 0 (p = 0.99). Other results unchanged |
| Capacity utilization + squared term | Both insignificant (p = 0.44, 0.41). No inverted-U |
| Drop 5 outliers | Website (p = 0.048), foreign ownership (p = 0.007) and firm age (p = 0.002) are all significant |
| **Employment growth as Y** | **Capacity utilization becomes positive and significant (β = 0.061, p = 0.050)**. Firm age stays negative |

## Interpretation for managers and policy

- **Capacity utilization and electricity reliability are not associated with *sales* growth across countries.** Firms running closer to capacity do not sell more in the following year. They do expand *employment* faster, which suggests that high utilization leads firms to hire before sales respond.
- **Digital adoption pays.** Economies where more firms have a website show faster sales growth. Programmes that bring small firms online are a low-cost growth lever.
- **Firm dynamism matters.** Economies with younger firm populations grow faster. Policies that ease entry and support young firms (registration, early-stage credit) matter more than firm size, which has no effect.
- **Foreign ownership** is associated with faster growth, but the evidence weakens once within-country correlation is accounted for.
- **Limitations:**
  - The data are country-level averages, not firm-level data, so the results describe economies, not individual firms.
  - The model is cross-sectional and the variables are measured at the same time, so these are associations, not causal effects.
  - R² is low (0.09): most of the variation in sales growth comes from factors outside the model, such as macro shocks and survey timing.
