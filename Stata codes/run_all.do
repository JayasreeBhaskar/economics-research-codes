/*
FILE:     run_all.do
PURPOSE:  Run the whole pipeline in order.
          EDIT THE FIRST LINE ONLY: the project root = the folder that contains
          do/ (these files), input_data/ (raw LSMS-ISA files by wave) and output/
          (put ETH_FINAL_plot.dta and ETH_FINAL_hh.dta here). Use forward slashes.
*/
global root "C:/path/to/project"      // <-- EDIT THIS LINE ONLY

do "$root/do/00_setup.do"
do "$root/do/01_soil_index_construction.do"
do "$root/do/02_construct_tfp.do"
do "$root/do/03_merge_soil_panel.do"
do "$root/do/04_main_specifications.do"
do "$root/do/05_robustness.do"
do "$root/do/06_figures_tables.do"
