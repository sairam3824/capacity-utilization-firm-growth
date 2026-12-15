# 01_prepare_data.R
# Builds the analysis dataset from the World Bank Enterprise Surveys (WB_ES.csv).
# Unit of observation: country x firm-size class (Small / Medium / Large),
# using each country's most recent survey that reports real sales growth.

library(data.table)

raw <- fread("WB_ES.csv",
             select = c("REF_AREA", "REF_AREA_LABEL", "INDICATOR",
                        "COMP_BREAKDOWN_1", "COMP_BREAKDOWN_2", "COMP_BREAKDOWN_3",
                        "TIME_PERIOD", "OBS_VALUE"))

indicators <- c(
  WB_ES_T_PERF1      = "sales_growth",       # Y: Real annual sales growth (%)
  WB_ES_T_PERF2      = "emp_growth",         # Annual employment growth (%), robustness Y
  WB_ES_T_T3         = "capacity_util",      # Capacity utilization (%), manufacturing firms
  WB_ES_T_FIN16      = "finance_constraint", # % firms citing finance as major constraint
  WB_ES_T_IN16       = "outages",            # % firms experiencing electrical outages
  WB_ES_T_IN12       = "elec_constraint",    # % firms citing electricity as major constraint
  WB_ES_T_TR16       = "exporter",           # % firms exporting >= 10% of sales directly
  WB_ES_T_T5         = "website",            # % firms with own website
  WB_ES_T_CAR7       = "foreign_own",        # % firms with >= 10% foreign ownership
  WB_ES_T_CAR1       = "firm_age",           # Age of establishment (years)
  WB_ES_T_GEND4      = "female_manager",     # % firms with a woman top manager
  WB_ES_T_BREADY_WK1 = "training"            # % firms offering formal training
)

sizes <- c(WB_ES_SIZE_3 = "Small", WB_ES_SIZE_2 = "Medium", WB_ES_SIZE_1 = "Large")

sub <- raw[INDICATOR %in% names(indicators) &
           COMP_BREAKDOWN_1 == "_T" &      # all sectors
           COMP_BREAKDOWN_3 == "_T" &      # no further breakdown
           COMP_BREAKDOWN_2 %in% names(sizes)]
sub[, var  := indicators[INDICATOR]]
sub[, size := sizes[COMP_BREAKDOWN_2]]

wide <- dcast(sub, REF_AREA + REF_AREA_LABEL + TIME_PERIOD + size ~ var,
              value.var = "OBS_VALUE", fun.aggregate = mean)

# Most recent survey per country that has the dependent variable
wide <- wide[!is.na(sales_growth)]
wide <- wide[, .SD[TIME_PERIOD == max(TIME_PERIOD)], by = REF_AREA]
wide[, size := factor(size, levels = c("Small", "Medium", "Large"))]

# World Bank region and income group, from https://api.worldbank.org/v2/country
# (downloaded 22 Oct 2026; TWN added by hand as "Taiwan, China": East Asia & Pacific, High income)
class <- fread("data/wb_country_class.csv")
wide <- merge(wide, class, by = "REF_AREA", all.x = TRUE)

fwrite(wide, "data/es_analysis.csv")
cat("Rows:", nrow(wide), " Countries:", uniqueN(wide$REF_AREA),
    " Survey years:", min(wide$TIME_PERIOD), "-", max(wide$TIME_PERIOD), "\n")
