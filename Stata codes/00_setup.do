/*
PROJECT:  Unobserved Productivity Differences and Heterogeneity in Soil Quality:
          Evidence from Ethiopia
FILE:     00_setup.do
PURPOSE:  Define project directory globals and the wave lookup tables used by
          01_soil_index_construction.do. Every other do-file calls this one.

HOW TO RUN:
  The ONLY thing to edit is the project root, which must be the folder that
  contains do/, input_data/ and output/. Either
    (a) open run_all.do, edit its first line and run it (runs everything), or
    (b) to run one file on its own, first type in the Stata command window:
          global root "C:/path/to/project"
        and then run the file.
  Use forward slashes in the path. Every do-file starts by calling this file.

DATA:     LSMS-ISA Ethiopia Socioeconomic Survey (ESS), Waves 1-5 (public,
          World Bank). Household geovariable files + main survey modules.

          The harmonised panel (ETH_FINAL_plot.dta, ETH_FINAL_hh.dta) follows
          Bentze, T., & Wollburg, P. (2025). A longitudinal cross-country dataset
          on agricultural productivity and welfare in sub-Saharan Africa.
          Scientific Data, 12, 1843. https://doi.org/10.1038/s41597-025-05639-9
          That harmonisation is not my own work; it must be placed in output/.
*/

// $root must already be set (see HOW TO RUN); stop with a clear message if not
if "$root" == "" {
    display as error `"Set the project root first:  global root "C:/path/to/project""'
    exit 198
}
local r "$root"          // keep root across the next line, whether or not clear all drops globals
clear all
global root "`r'"
set more off

//-------------------------------------------------------------------------

global input  "$root/input_data"               // raw LSMS-ISA files (by wave)
global temp   "$root/temp_data"                // intermediate panel files
global output "$root/output"                   // final datasets, tables, figures

cap mkdir "$temp"
cap mkdir "$output"

//-------------------------------------------------------------------------
// Wave lookup tables (globals, so that they are visible in the other do-files).
// Raw input folders contain spaces, temp folders do not; the household
// identifier variable name differs by wave in the raw geovariable files.

global waves 1 2 3 4 5

global ifold1 "ESS 11"
global ifold2 "ESS 13"
global ifold3 "ESS 15"
global ifold4 "ESS 18"
global ifold5 "ESS 21"

global tfold1 "ESS11"
global tfold2 "ESS13"
global tfold3 "ESS15"
global tfold4 "ESS18"
global tfold5 "ESS21"

global rawfile1 "Pub_ETH_HouseholdGeovariables_Y1.dta"
global rawfile2 "Pub_ETH_HouseholdGeovars_Y2.dta"
global rawfile3 "ETH_HouseholdGeovars_y3.dta"
global rawfile4 "ETH_HouseholdGeovariables_Y4.dta"
global rawfile5 "eth_householdgeovariables_y5.dta"

global idvar1 "household_id"
global idvar2 "household_id2"
global idvar3 "household_id2"
global idvar4 "household_id"
global idvar5 "household_id"

foreach w of global waves {
    cap mkdir "$temp/${tfold`w'}"
}
