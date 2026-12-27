# Load the necessary library
library(tidyverse)
library(dplyr)
library(stringr)
library(sqldf)

################# This section will merge PRODCT and PACKAGE so the NDC and Application Number can be derived. 
################# It will then filter for FDA application types releveent to this study, keeping only variables needed for the analysis

# Read the Excel files
package <- read_tsv("package.xls")
product <- read_tsv("product.txt")

# Merge the data frames by PRODUCTID
merged_FDA_NDC_data <- merge(package, product, by = "PRODUCTID", all = TRUE)


# Drop fields not needed and re-order. Re: filter, see: https://www.fda.gov/drugs/data-standards-manual-monographs/data-standards-manual-monograph-marketing-category
clean_ndc <- merged_FDA_NDC_data %>%
  
  #These are the only types under investigation. 
  filter(MARKETINGCATEGORYNAME %in% c("ANDA", "NDA", "NDA AUTHORIZED GENERIC")) %>%  
  
  #Create Appl_No with marketing category prefix removed
  mutate(Appl_No = str_remove_all(APPLICATIONNUMBER, "^(NDA|ANDA|BN)")) %>%
  
  #keep only needed variables
  select(Appl_No,
         NDCPACKAGECODE,
         PKG_START_MKTGDATE := STARTMARKETINGDATE.x, 
         #STARTMARKETINGDATE.y, 
         PROPRIETARYNAME, 
         NONPROPRIETARYNAME, 
         ACTIVE_NUMERATOR_STRENGTH,
         DOSAGEFORMNAME,
         ROUTENAME,
         PHARM_CLASSES,
         DEASCHEDULE,
         MARKETINGCATEGORYNAME)
  

#Convert 10-digit NDC to standard 11-digit NDC used by Medicaid.
convert_ndc <- function(ndc) {
  # Check if NDC code is missing or likely to cause errors
  if (is.na(ndc) || !grepl("^\\d{4,5}-\\d{3,4}-\\d{1,2}$", ndc)) {
    return(NA)  # Return NA for invalid or missing NDC formats
  }
  
  # Split the NDC into its parts
  parts <- unlist(strsplit(ndc, split = "-"))
  
  # Apply the correct padding based on the part lengths
  if (nchar(parts[1]) == 4) {
    # 4-4-2 format: Add zero to the first segment
    return(paste0("0", parts[1], "-", parts[2], "-", parts[3]))
  } else if (nchar(parts[2]) == 3) {
    # 5-3-2 format: Add zero to the second segment
    return(paste0(parts[1], "-0", parts[2], "-", parts[3]))
  } else if (nchar(parts[3]) == 1) {
    # 5-4-1 format: Add zero to the third segment
    return(paste0(parts[1], "-", parts[2], "-0", parts[3]))
  } else {
    return(NA)  # Return NA if the format is still unrecognized
  }
}

# Apply the conversion function to create the 11-digit NDC format
clean_ndc$NDC_11 = sapply(clean_ndc$NDCPACKAGECODE, convert_ndc)

# Create another variable for the 11-digit format without dashes to match Medicaid format
clean_ndc$ndc = gsub("-", "", clean_ndc$NDC_11)

# Drop redundant fields and re-arrage
NDC_Medicaid_XWalk <- clean_ndc %>%

  
  #keep only needed variables
  select(ndc,
         Appl_No,
         PKG_START_MKTGDATE, 
         #STARTMARKETINGDATE.y, 
         PROPRIETARYNAME, 
         NONPROPRIETARYNAME, 
         ACTIVE_NUMERATOR_STRENGTH,
         DOSAGEFORMNAME,
         ROUTENAME,
         PHARM_CLASSES,
         DEASCHEDULE,
         MARKETINGCATEGORYNAME)

# Writing out the data frame to a CSV file named 'FDA_NDC_Crosswalk.csv'  This can now link to Medicaid Data to determine treatment and control groups
write.csv(NDC_Medicaid_XWalk, "FDA_NDC_Crosswalk.csv", row.names = FALSE)
