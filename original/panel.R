library(readr)
library(dplyr)
library(openxlsx)

# Load the data files for 2022 and 2023
#data_2022_TX = read_csv("2022 TX Drug Utilization.csv")
#data_2023_TX = read_csv("2023 TX Drug Utilization.csv")

#data_2022_AK = read_csv("2022 Alaska DUD.csv")
#data_2023_AK = read_csv("2023 Alaska DUD.csv")

data_2022 = read_csv("2022 National Drug Utilization.csv")
data_2023 = read_csv("2023 National Drug Utilization.csv")

# Append 2023 data to 2022 data
#combined_data = rbind(data_2022, data_2023)
combined_data = rbind(data_2022, data_2023)

# Exclude rows where suppression_used is TRUE, these indicate data is suppressed for privacy
panel = subset(combined_data, suppression_used == FALSE)

# Load the NDC crosswalk data
ndc_crosswalk = read_csv("FDA_NDC_Crosswalk.csv")

# Merge the combined data with the NDC crosswalk
# Bring in additional variables: Related to Appl_No, PROPRIETARYNAME, NONPROPRIETARYNAME, MARKETINGCATEGORYNAME
panel_merged = merge(panel, ndc_crosswalk, by="ndc", all_x=True)

# Load the First Generics data, which contains Appl_No indicating first generics
first_generics = read_csv("2022FirstGenerics.csv")

# Assuming first_generics contains additional columns you don't need:
#first_generics_subset = first_generics[, c("ndc", "is_first_generic")]

# rename NDC to lower case for easier merge
colnames(first_generics)[colnames(first_generics) == "NDC"] <- "ndc"
first_generics['is_first_generic'] = 1  # Create an indicator for first generics

# Merge First Generics indicator onto the merged data using Appl_No
#panel_merged = merge(panel_merged, first_generics[['Appl_No', 'is_first_generic']], on="Appl_No", how="left")

# Merge the first generics list with your main drug dataset
# This allows us to identify brand drugs which faced a first generic entry in 2022, by its associated NONPRORPIETARY NAME
panel_merged <- merge(panel_merged, first_generics, by = "Appl_No", all.x = TRUE)

# Create the faced_first_generic variable
# Initialize with zeros (meaning no first generic faced)
panel_merged$faced_first_generic <- 0

# Set faced_first_generic to 1 for brand drugs facing their first generics, which is designated by application type NDA for the same active drug ingredient
panel_merged$faced_first_generic[panel_merged$MARKETINGCATEGORYNAME == "NDA" & panel_merged$NONPROPRIETARYNAME %in% panel_merged$NONPROPRIETARYNAME[first_generics$Appl_No == panel_merged$Appl_No]] <- 1

panel_national <- panel_merged %>%
  select(ndc := ndc.x, 
         utilization_type,
         state,
         package_size,
         year,
         quarter,
         units_reimbursed,
         number_of_prescriptions,
         total_amount_reimbursed,
         PROPRIETARYNAME,
         NONPROPRIETARYNAME,
         ACTIVE_NUMERATOR_STRENGTH,
         DOSAGEFORMNAME,
         ROUTENAME,
         PHARM_CLASSES,
         DEASCHEDULE,
         MARKETINGCATEGORYNAME,
         faced_first_generic
         )

# Save the prepared data for further analysis
write.csv(panel_national, "Prepared_Drug_Utilization_Data.csv", fileEncoding = "UTF-8", row.names = FALSE)
#write.csv(panel_national, "Prepared_Drug_UtilizationTX_Data.csv", fileEncoding = "UTF-8", row.names = FALSE)
#write_excel_csv(panel_national, "Prepared_Drug_UtilizationTX_Data.csv")
#write_rds(file = "Prepared_Drug_UtilizationTX_Data.rds", x = panel_national)
#write.xlsx(panel_national, "Prepared_Drug_UtilizationAK_Data.xlsx")
################################ Grab Sample, 


