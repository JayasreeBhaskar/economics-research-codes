/*
FILE:     01_soil_index_construction.do
PURPOSE:  Build a standardised soil-quality index for each household-wave from
          three plot characteristics in the LSMS-ISA household geovariable files:
            sq1 = nutrient availability
            sq3 = rooting conditions
            sq7 = workability
          Requires 00_setup.do (called below).

METHOD:
  1. Recode each raw component to a 1-4 ordinal scale, reverse-coded so that
     4 = best quality (no/slight constraint); raw categories 5/6/7
     (non-soil / other / not applicable) are set to missing.
  2. Standardise each recoded component to mean 0, sd 1.
  3. Average the three standardised components into a single index, then
     re-standardise the average (soil_index_std). The three ordinal components
     (sq1_ord, sq3_ord, sq7_ord) are kept alongside it: the main specification
     enters them separately, and soil_index_std is the composite-index
     robustness check in 05_robustness.do (sq3 and sq7 are correlated, r = 0.72).
  4. Repeat for each of the 5 waves and append into one household-wave panel,
     keyed on hh_id_merge (the harmonised cross-wave household identifier).
*/

do "$root/do/00_setup.do"

foreach w of global waves {

    use "$input/${ifold`w'}/${rawfile`w'}", clear

    // Harmonise the household identifier name across waves
    rename ${idvar`w'} hh_id_merge

    // Step 1: recode to ordinal 1-4, reverse-coded (4 = best quality)
    foreach v in sq1 sq3 sq7 {
        recode `v' (1=4) (2=3) (3=2) (4=1) (5 6 7 = .), gen(`v'_ord)
    }

    // Step 2: standardise each component
    foreach v in sq1_ord sq3_ord sq7_ord {
        egen `v'_z = std(`v')
    }

    // Step 3: equal-weighted composite, re-standardised.
    // (The composite is missing if any one component is missing.)
    gen soil_index_ord = (sq1_ord_z + sq3_ord_z + sq7_ord_z) / 3
    egen soil_index_std = std(soil_index_ord)

    gen wave = `w'

    keep hh_id_merge wave sq1_ord sq3_ord sq7_ord soil_index_std
    drop if missing(hh_id_merge)

    save "$temp/${tfold`w'}/soil_ordinal_w`w'.dta", replace
}

// Append all waves into a single soil-quality panel
use "$temp/${tfold1}/soil_ordinal_w1.dta", clear
forvalues w = 2/5 {
    append using "$temp/${tfold`w'}/soil_ordinal_w`w'.dta"
}

isid hh_id_merge wave            // stops with an error if a household-wave appears twice
tab wave
summarize soil_index_std sq1_ord sq3_ord sq7_ord

save "$temp/soil_panel_ordinal.dta", replace
