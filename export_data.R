# Exports Cup Series results from nascaR.data to CSV for the notebook to
# read directly, avoiding rpy2 in-process calls.
#
# Requires: install.packages("nascaR.data")
#
# Usage: Rscript export_data.R

library(nascaR.data)

out_dir <- file.path("data", "raw")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
out_path <- file.path(out_dir, "cup_2016_2021_results.csv")

cup_df <- load_series("cup")

# Inspect before trusting the schema — nascaR.data's column names aren't
# locked in here, so confirm the season column and driver/team fields
# actually look like this before building downstream cells on them.
print(colnames(cup_df))
print(head(cup_df))

season_col <- "Season"  # TODO: confirm against printed columns above
results <- cup_df[cup_df[[season_col]] >= 2016 & cup_df[[season_col]] <= 2021, ]
results$is_2020 <- results[[season_col]] == 2020

write.csv(results, out_path, row.names = FALSE)
