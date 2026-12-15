# Capacity Utilization, Electricity and Firm Growth

An econometric study of what drives firm growth across 174 countries, using the
[World Bank Enterprise Surveys](https://data360.worldbank.org/en/dataset/WB_ES) (WBES).
It asks whether firms that run closer to capacity, and firms with more reliable electricity, grow faster.
Two outcomes are compared:

- **Scenario 1:** real annual sales growth (%)
- **Scenario 2:** annual employment growth (%)

Each observation is one country × firm-size class (Small / Medium / Large), taken from the country's
most recent survey that reports real sales growth. The final sample has 457 observations from
174 countries, with surveys dated 2009–2026.

## Key findings

| | Sales growth | Employment growth |
|---|---|---|
| Capacity utilization (Model 2) | Not significant (β = −0.043, p = 0.56) | **Positive and significant** (β = 0.061, p = 0.050) |
| Electrical outages | Not significant | Not significant |
| Firms with a website | **+0.64 pts per 10 pp** (p = 0.046) | Not significant (p = 0.15) |
| Average firm age | **−0.26 pts per year** (p = 0.002) | **−0.18 pts per year** (p < 0.001) |

All p-values use standard errors clustered by country.

- Capacity utilization and electricity reliability are **not** associated with sales growth across countries.
  Firms near capacity do hire faster, though, which suggests they add staff before their sales respond.
- **Digital adoption** (having a website) and **younger firm populations** are associated with faster sales growth.
- Diagnostics show heteroscedasticity and within-country correlation. The preferred estimates therefore use
  country-clustered standard errors, and the conclusions hold after dropping outliers.

The full write-up is in [`output/sales_growth/results_summary.md`](output/sales_growth/results_summary.md).

## Repository layout

```
.
├── R/
│   ├── 01_prepare_data.R          # Build the analysis dataset from the raw WBES extract
│   ├── 02_preliminary_analysis.R  # Early estimates (visual abstract)
│   ├── 03_final_models.R          # Final models, diagnostics, hypothesis tests, robustness
│   ├── 04_compare_scenarios.R     # Sales vs employment growth, side by side
│   └── 05_slide_charts.R          # Grayscale charts for the presentation
├── data/
│   ├── es_analysis.csv            # Analysis dataset (output of 01_prepare_data.R)
│   └── wb_country_class.csv       # World Bank region and income group per country
├── output/
│   ├── sales_growth/              # Scenario 1: results, tables/*.csv, figures/*.png
│   ├── emp_growth/                # Scenario 2: results, tables/*.csv, figures/*.png
│   ├── comparison/                # Both scenarios side by side
│   └── slides/                    # Charts used in the presentation
└── visual_abstract/               # Visual abstracts, project summary, presentation script
```

## Methodology

1. **Model 1, simple regression:** sales growth on capacity utilization.
2. **Model 2, multiple regression:** adds outages, exporter share, website, foreign ownership, firm age
   and woman top manager, plus firm-size, region and income-group dummies. Base categories are Small firms,
   Europe & Central Asia, and Low income. The specification is built up step by step and compared with
   nested F-tests, adjusted R² and the RESET test.
3. **Diagnostics:** Durbin-Watson, Breusch-Pagan, White, Jarque-Bera, VIF and influential observations.
4. **Corrections:** HC1 robust standard errors and standard errors clustered by country.
5. **Inference:** one- and two-sided t-tests, joint F-tests and 95% confidence intervals.
6. **Robustness:** an electricity-constraint measure in place of outages, a squared capacity-utilization term,
   dropping outliers, and employment growth as an alternative dependent variable.

## Reproducing the results

### Requirements

- R ≥ 4.0
- Packages: `data.table`, `lmtest`, `sandwich`, `broom`

```r
install.packages(c("data.table", "lmtest", "sandwich", "broom"))
```

### Data

The processed dataset `data/es_analysis.csv` is included, so you can start at step 2 below.

To rebuild it from scratch, download the full Enterprise Surveys indicator extract (CSV) from
<https://data360.worldbank.org/en/dataset/WB_ES> and save it as `WB_ES.csv` in the repository root.
The file is about 495 MB, which is over GitHub's file-size limit, so it is not committed.

### Run

Run every script from the repository root:

```bash
Rscript R/01_prepare_data.R                    # optional, needs WB_ES.csv
Rscript R/02_preliminary_analysis.R
Rscript R/03_final_models.R sales_growth       # Scenario 1
Rscript R/03_final_models.R emp_growth         # Scenario 2
Rscript R/04_compare_scenarios.R
Rscript R/05_slide_charts.R
```

## Limitations

- The data are country-level averages by firm-size class, not firm-level microdata, so the results describe
  economies rather than individual firms.
- The design is cross-sectional with all variables measured at the same time, so the estimates are associations,
  not causal effects.
- R² is low (≈ 0.09). Most of the variation in growth comes from factors outside the model.

## Data source and citation

World Bank, *Enterprise Surveys*, via the World Bank Data360 platform:
<https://data360.worldbank.org/en/dataset/WB_ES>. Country region and income classifications come from the
[World Bank API](https://api.worldbank.org/v2/country). The World Bank data are subject to the World Bank's own
terms of use.

## License

The code and analysis in this repository are released under the [MIT License](LICENSE).
