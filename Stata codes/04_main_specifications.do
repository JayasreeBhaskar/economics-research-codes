/*
FILE:     04_main_specifications.do
PURPOSE:  Estimate the relationship between soil quality and farm TFP,
          building up from a naive regression to the preferred Mundlak
          specification (paper Table 4).

OUTCOME:  tfp_lp - log TFP from Levinsohn-Petrin estimation
KEY REGRESSORS: sq1_ord, sq3_ord, sq7_ord - nutrient availability, rooting
          conditions, workability (1-4 ordinal, 4 = best)

NOTE:     Soil quality is treated as time-invariant, so its household means are
          not added to the Mundlak terms (they would be collinear with it). The
          Mundlak terms are the household means of the time-varying controls.
*/

do "$root/do/00_setup.do"
use "$output/ETH_working_tfp_new_index.dta", clear

// Household means of time-varying controls (Mundlak device)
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
// Column 1: naive - TFP on soil quality only
reg tfp_lp `soil', robust
eststo spec1

// Column 2: household controls, plot/climate controls, shocks, AEZ and wave FE
reg tfp_lp `soil' `hhctrl' `shocks' `geo', robust
eststo spec2

// Column 3 (preferred): add the Mundlak terms
reg tfp_lp `soil' `hhctrl' `shocks' `geo' `mundlak', robust
eststo spec3

// Sensitivity (not in the paper table): same as column 3 with standard errors
// clustered by household, since households appear in several waves
reg tfp_lp `soil' `hhctrl' `shocks' `geo' `mundlak', vce(cluster hh_id_obs)
eststo spec3_cl

esttab spec1 spec2 spec3 spec3_cl using "$output/main_results.rtf", ///
    label replace se star(* 0.10 ** 0.05 *** 0.01) ///
    mtitles("Soil only" "Controls" "Mundlak" "Mundlak, clustered") ///
    title("TFP and Soil Quality: Naive, Controlled, and Mundlak Specifications")
