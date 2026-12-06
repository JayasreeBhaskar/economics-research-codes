/*
FILE:     05_robustness.do
PURPOSE:  Robustness checks for the preferred Mundlak specification in
          04_main_specifications.do (paper Table 5 and attrition discussion).

CHECKS:
  A. Composite soil index in place of the three components - our index
     (soil_index_std) and the Bentze-Wollburg index (soil_fertility_index).
  B. Balanced-subsample check - households observed in >= 3 waves.
  C. Attrition probit - do wave-1 characteristics predict appearing in one wave only?
  D. Alternative output measure - TFP re-estimated on log harvest quantity (kg)
     instead of log harvest value (USD).
*/

do "$root/do/00_setup.do"
use "$output/ETH_working_tfp_new_index.dta", clear

bysort hh_id_obs: egen mean_hh_size     = mean(hh_size)
bysort hh_id_obs: egen mean_asset       = mean(hh_asset_index)
bysort hh_id_obs: egen mean_irrigated   = mean(irrigated)
bysort hh_id_obs: egen mean_dist_market = mean(dist_market)
bysort hh_id_obs: egen mean_nonfarm     = mean(nonfarm_enterprise)
bysort hh_id_obs: egen mean_educ        = mean(hh_primary_education)

local soil    sq1_ord sq3_ord sq7_ord
local hhctrl  hh_size hh_primary_education hh_asset_index irrigated dist_market nonfarm_enterprise
local shocks  drought_shock rain_shock flood_shock crop_shock
local geo     elevation twi i.agro_ecological_zone i.wave
local mundlak mean_hh_size mean_asset mean_irrigated mean_dist_market mean_nonfarm mean_educ

//-------------------------------------------------------------------------
// Preferred specification (Table 5 column 1 = Table 4 column 3)
reg tfp_lp `soil' `hhctrl' `shocks' `geo' `mundlak', robust
eststo r_preferred

//-------------------------------------------------------------------------
// A. Composite indices
correlate sq1_ord sq3_ord sq7_ord

reg tfp_lp soil_index_std `hhctrl' `shocks' `geo' `mundlak', robust
eststo r_our_index

reg tfp_lp soil_fertility_index `hhctrl' `shocks' `geo' `mundlak', robust
eststo r_bw_index

//-------------------------------------------------------------------------
// B. Balanced subsample (households observed in >= 3 waves)
bysort hh_id_obs: gen n_waves = _N
reg tfp_lp `soil' `hhctrl' `shocks' `geo' `mundlak' if n_waves >= 3, robust
eststo r_balanced

//-------------------------------------------------------------------------
// D. Alternative output measure: harvest quantity (kg) instead of value (USD).
// TFP is re-estimated by LP on log harvest_kg. NOTE: the residual must use the
// log of kg (ly_kg), not the log of value (ly).
drop if missing(harvest_kg) | harvest_kg == 0
gen ly_kg = ln(harvest_kg)
count
tab wave

set seed 20260101
levpet ly_kg, free(ll) proxy(lm) capital(lk) reps(50) level(95)
matrix list e(b)
scalar bk_ll = _b[ll]
scalar bk_lk = _b[lk]
display "LP elasticities (kg): labour = " bk_ll "  land = " bk_lk
assert abs(bk_ll - 0.4202745) < 0.005 & abs(bk_lk - 0.4076765) < 0.005   // paper Table 5 note

gen ly_kg_hat = bk_ll*ll + bk_lk*lk
gen tfp_kg_lp = ly_kg - ly_kg_hat
summarize tfp_kg_lp, detail
winsor2 tfp_kg_lp, cuts(1 99) replace

reg tfp_kg_lp `soil' `hhctrl' `shocks' `geo' `mundlak', robust
eststo r_kg_output

//-------------------------------------------------------------------------
esttab r_preferred r_our_index r_bw_index r_kg_output r_balanced ///
    using "$output/robustness_results.rtf", ///
    label replace se star(* 0.10 ** 0.05 *** 0.01) ///
    mtitles("Preferred" "Our index" "BW index" "Harvest kg" "Balanced >=3 waves") ///
    title("Robustness checks")

//-------------------------------------------------------------------------
// C. Attrition probit - does the wave-1 farm/household profile predict
// appearing in a single wave only?
use "$output/ETH_FINAL_plot.dta", clear
drop if urban == 1

collapse (first) farm_size ag_asset_index urban elevation ///
    dist_market formal_education_manager, ///
    by(hh_id_obs wave)

bysort hh_id_obs: gen n_waves_seen = _N
gen attrites = (n_waves_seen == 1)
keep if wave == 1

tab attrites
probit attrites farm_size ag_asset_index urban ///
    elevation dist_market formal_education_manager, robust
margins, dydx(*)
