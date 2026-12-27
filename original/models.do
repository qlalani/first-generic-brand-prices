* open the data file
import delimited "Data/Prepared_Drug_Utilization_Data.csv", clear

* Drop observations where state equals XX, which represent national aggregated values
drop if state == "XX"

* Generate outcome variable
gen log_PricePerUnit = log(total_amount_reimbursed / units_reimbursed)
gen Treatment = (faced_first_generic == 1)
gen Post = (year == 2023)
encode state, gen(state_code)
encode routename, gen(route)

* Simple Model
reg log_PricePerUnit Treatment, vce(cl ndc)
est sto simple

* Simple DD, isolate effect first generic entry on price
reg log_PricePerUnit i.Treatment i.Post i.Treatment#i.Post, vce(cl ndc) 
est sto dd

* Add control for drug specific effects
qui: reg log_PricePerUnit i.Treatment i.Post i.Treatment#i.Post i.route , vce(cl ndc) 
est sto ddr

* Add control for drug and time effects
qui: reg log_PricePerUnit i.Treatment i.Post i.Treatment#i.Post i.route i.quarter, vce(cl ndc) 
est sto ddrq

* Control for drug and time effects, weights the estimates for number of prescriptions
qui: reg log_PricePerUnit i.Treatment i.Post i.Treatment#i.Post i.route i.quarter [aw=number_of_prescriptions], vce(cl ndc)
est sto ddrqw

est tab simple dd ddr ddrq ddrqw, keep(Treatment#Post) b(%5.3f) se(%5.3f) p(%5.3f)
