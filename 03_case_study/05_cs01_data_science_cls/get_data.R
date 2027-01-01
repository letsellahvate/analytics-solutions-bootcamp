# Rebuilds Kaggle's train.csv, test.csv and sampleSubmission.csv from the public
# UCI Covertype file. Skip this if you downloaded the files from Kaggle into data/.
#
# UCI keeps the rows in order: the first 15,120 are Kaggle's training set and the
# last 565,892 are its test set. UCI also has the answers for the test rows, so
# they are dropped here and never saved or used.

library(data.table)

dir.create("data", showWarnings = FALSE)

files <- file.path("data", c("train.csv", "test.csv", "sampleSubmission.csv"))
if (any(file.exists(files))) stop("data/ already has files. Delete them first to rebuild.")

folder <- tempfile("covtype")
dir.create(folder)
zip_file <- file.path(folder, "covertype.zip")
options(timeout = 300)
download.file("https://archive.ics.uci.edu/static/public/31/covertype.zip",
              zip_file, mode = "wb")
unzip(zip_file, files = "covtype.data.gz", exdir = folder)

covtype <- fread(file.path(folder, "covtype.data.gz"))
setnames(covtype, c(
  "Elevation", "Aspect", "Slope",
  "Horizontal_Distance_To_Hydrology", "Vertical_Distance_To_Hydrology",
  "Horizontal_Distance_To_Roadways",
  "Hillshade_9am", "Hillshade_Noon", "Hillshade_3pm",
  "Horizontal_Distance_To_Fire_Points",
  paste0("Wilderness_Area", 1:4), paste0("Soil_Type", 1:40), "Cover_Type"
))
covtype[, Id := .I]
setcolorder(covtype, "Id")

train <- covtype[Id <= 15120]
test <- covtype[Id > 15120][, Cover_Type := NULL]

fwrite(train, files[1])
fwrite(test, files[2])
fwrite(test[, .(Id, Cover_Type = 1L)], files[3])
