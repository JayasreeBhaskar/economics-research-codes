/*
FILE:     02_construct_tfp.do
PURPOSE:  Build the household-wave working dataset and estimate farm-level
          TFP via Levinsohn-Petrin. Produces ETH_working_tfp.dta, which
          03_merge_soil_panel.do then merges the soil-quality panel into.

STEPS:
  1. Collapse plot-level records to one household-wave observation (sum
     harvest/input quantities across plots; take the max of plot-level 0/1
     shock and technology indicators; take the first value of
     household/geographic variables that do not vary across plots).
  2. Merge in household-level characteristics from the household file.
  3. Construct log output, labour, land and materials and estimate the
     Levinsohn-Petrin production function.
  4. TFP = log output minus the LP-predicted contribution of labour and land,
     winsorised at the 1st/99th percentile.

NOTE:     ETH_FINAL_plot.dta and ETH_FINAL_hh.dta are the harmonised panel of
          Bentze & Wollburg (2025) (see 00_setup.do). Everything from here on
          is original to this project.
*/

do "$root/do/00_setup.do"
use "$output/ETH_FINAL_plot.dta", clear
drop if urban == 1

//-------------------------------------------------------------------------
// Collapse plot-level records to one household-wave observation.
// The collapse key must be hh_id_obs with hh_id_merge carried along via (first):
// collapsing on hh_id_merge directly produced duplicate household-wave pairs.
// rain_shock, flood_shock and pests_shock are collapsed here (max = 1 if any
// plot reported the shock) so that every shock used in 04/05 is in the file.
collapse (sum) harvest_kg harvest_value_USD ///
               seed_value_USD inorganic_fertilizer_value_USD ///
               total_labor_days plot_area ///
         (max) irrigated organic_fertilizer inorganic_fertilizer ///
               improved used_pesticides ///
               crop_shock drought_shock rain_shock flood_shock pests_shock ///
               tractor ///
         (first) hh_id_merge pw strataid ///
                 admin_1 admin_1_name ea_id_obs ///
                 lat_modified lon_modified ///
                 elevation dist_market agro_ecological_zone twi ///
                 nutrient_availability rooting_conditions ///
                 workability soil_fertility_index, ///
         by(hh_id_obs wave)

merge 1:1 hh_id_merge wave using "$output/ETH_FINAL_hh.dta", ///
    keep(master match) nogen ///
    keepusing(hh_size hh_primary_education hh_dependency_ratio ///
              hh_electricity_access hh_asset_index ///
              nonfarm_enterprise totcons_USD urban HDDS ///
              nb_fallow_plots nb_plots share_kg_sold hh_shock)

xtset hh_id_obs wave
// two rows have no hh_id_obs (they carry no household data); missok allows them,
// but still stops if any real household-wave appears twice
isid hh_id_obs wave, missok

//-------------------------------------------------------------------------
// Production function variables
gen materials_USD = seed_value_USD + inorganic_fertilizer_value_USD

gen ly = ln(harvest_value_USD)
gen ll = ln(total_labor_days + 1)
gen lk = ln(plot_area)
gen lm = ln(materials_USD + 1)

drop if missing(ly) | harvest_value_USD == 0
drop if missing(lk) | plot_area == 0

count
tab wave

//-------------------------------------------------------------------------
// Levinsohn-Petrin estimation (labour free, land state, materials as proxy).
// The seed only fixes the bootstrap draws behind the standard errors.
set seed 20260101
levpet ly, free(ll) proxy(lm) capital(lk) reps(50) level(95)
matrix list e(b)                      // check the coefficient names if the next lines fail

// Fitted values are built from the stored LP coefficients rather than via
// `predict, omega`, which gave an implausible TFP distribution on this sample.
scalar b_ll = _b[ll]
scalar b_lk = _b[lk]
display "LP elasticities: labour = " b_ll "  land = " b_lk
// Guard: the paper's Table 3 reports labour 0.499 and land 0.256
assert abs(b_ll - 0.4994104) < 0.005 & abs(b_lk - 0.2564934) < 0.005

gen ly_hat = b_ll*ll + b_lk*lk
gen tfp_lp = ly - ly_hat

summarize tfp_lp, detail

//-------------------------------------------------------------------------
// Winsorise at the 1st/99th percentile rather than dropping extreme observations
winsor2 tfp_lp, cuts(1 99) replace
summarize tfp_lp, detail

histogram tfp_lp, normal ///
    title("TFP Distribution") ///
    xtitle("Log TFP (Levinsohn-Petrin)") ytitle("Density")

save "$output/ETH_working_tfp.dta", replace
