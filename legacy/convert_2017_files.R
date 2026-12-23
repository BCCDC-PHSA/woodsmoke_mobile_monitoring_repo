# Convert files from the 2017 equipment, which had a separate GPS, to the format
# that the app reads now, in which the Aethalometer files include the GPS data.
#
# Run from the root of the repository, giving the folder to convert and a new
# folder for the converted copies:
#
#   Rscript legacy/convert_2017_files.R <old folder> <new folder>
#
# The first folder must contain TripList.csv and the folders Aeth, GPS and Neph,
# with files named like Trip1_AE33.txt, Trip1_GPS.csv and Trip1_Aurora.TXT. The
# original files are not changed.
#
# GPS positions are matched to Aethalometer readings by the exact second, as the
# app did in 2017. This relies on the clocks of the two instruments agreeing.
# Readings without a match are kept, with a position of 0, which is what the
# newer equipment records when it has no position.

aeth_columns <- 67

# Read lines without quotes, Windows line endings or a byte order mark. Work in
# bytes, because the files don't all have the same encoding.
read_clean_lines <- function(path) {
  lines <- readLines(path, warn = FALSE)
  lines <- sub("^\xEF\xBB\xBF", "", lines, useBytes = TRUE)
  gsub("[\"\r]", "", lines, useBytes = TRUE)
}

# Find the file for a trip. Extensions can be in upper or lower case.
find_trip_file <- function(folder, trip, instrument) {
  pattern <- paste0("^Trip", trip, "_", instrument, "\\.[A-Za-z]+$")
  path <- list.files(folder, pattern = pattern, full.names = TRUE)
  if (length(path) != 1) {
    stop("Expected 1 ", instrument, " file for trip ", trip, " in ", folder)
  }
  path
}

# Dates change from YY-MM-DD to MM/DD/YYYY
convert_trip_list <- function(path) {
  trip_list <- read.csv(path, colClasses = "character", check.names = FALSE)
  dates <- as.Date(trip_list$Date, format = "%y-%m-%d")
  if (anyNA(dates)) {
    stop("Some dates in ", path, " are not in the format YY-MM-DD")
  }
  trip_list$Date <- format(dates, "%m/%d/%Y")
  names(trip_list)[names(trip_list) == "DOW"] <- "DayOfWeek"
  list(table = trip_list, file_dates = format(dates, "%Y%m%d"))
}

# Get the time and position of each GPS record. Positions stay as text, in
# degrees and minutes together, which is also how the newer files have them.
read_gps <- function(path) {
  fields <- strsplit(read_clean_lines(path)[-1], ",", fixed = TRUE)
  gps <- data.frame(
    time = paste(
      gsub("-", "/", trimws(vapply(fields, `[`, "", 2)), fixed = TRUE),
      trimws(vapply(fields, `[`, "", 3))
    ),
    latitude = trimws(vapply(fields, `[`, "", 4)),
    longitude = trimws(vapply(fields, `[`, "", 5))
  )
  gps[!duplicated(gps$time), ]
}

# Add the 15 columns that the newer files have. Those that the 2017 equipment
# didn't record are NA.
convert_aeth <- function(aeth_path, gps_path, new_path) {
  lines <- read_clean_lines(aeth_path)
  is_reading <- grepl("^[0-9]{4}/[0-9]{2}/[0-9]{2} ", lines, useBytes = TRUE)
  header <- lines[seq_len(which(is_reading)[1] - 1)]
  readings <- trimws(lines[is_reading])

  fields <- strsplit(readings, "[[:space:]]+")
  complete <- lengths(fields) == aeth_columns
  readings <- readings[complete]
  times <- vapply(fields[complete], \(x) paste(x[1], x[2]), "")

  gps <- read_gps(gps_path)
  match_row <- match(times, gps$time)
  matched <- !is.na(match_row)
  position <- function(values) {
    ifelse(matched, sub("^-", "", values[match_row]), "0")
  }
  hemisphere <- function(values, positive, negative) {
    ifelse(
      matched,
      ifelse(startsWith(values[match_row], "-"), negative, positive),
      "NA"
    )
  }

  new_readings <- paste(
    readings,
    "0 0 0 NA",
    position(gps$latitude),
    hemisphere(gps$latitude, "N", "S"),
    position(gps$longitude),
    hemisphere(gps$longitude, "E", "W"),
    "NA NA NA NA NA NA NA"
  )
  writeLines(c(header, new_readings), new_path, useBytes = TRUE)

  c(
    readings = length(readings),
    with_gps = sum(matched),
    dropped = sum(!complete)
  )
}

# Dates change from DD/MM/YYYY to YYYY-MM-DD
convert_neph <- function(path, new_path) {
  lines <- read_clean_lines(path)
  complete <- lengths(strsplit(lines, ",", fixed = TRUE)) == 8
  new_lines <- sub(
    "^([0-9]{2})/([0-9]{2})/([0-9]{4}) ",
    "\\3-\\2-\\1 ",
    lines[complete]
  )
  if (!all(grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2} ", new_lines))) {
    stop("Some dates in ", path, " are not in the format DD/MM/YYYY")
  }
  writeLines(new_lines, new_path)

  c(readings = sum(complete), dropped = sum(!complete))
}

convert_folder <- function(old_folder, new_folder) {
  if (file.exists(new_folder)) {
    stop(new_folder, " already exists. Choose a new folder.")
  }

  trips <- convert_trip_list(file.path(old_folder, "TripList.csv"))
  dir.create(file.path(new_folder, "Aeth"), recursive = TRUE)
  dir.create(file.path(new_folder, "Neph"))
  write.csv(
    trips$table,
    file.path(new_folder, "TripList.csv"),
    row.names = FALSE,
    quote = FALSE
  )

  for (i in seq_len(nrow(trips$table))) {
    trip <- trips$table$Trip[i]
    new_name <- function(instrument) {
      paste0("Trip", trip, "_", instrument, "_", trips$file_dates[i], ".txt")
    }
    aeth <- convert_aeth(
      find_trip_file(file.path(old_folder, "Aeth"), trip, "AE33"),
      find_trip_file(file.path(old_folder, "GPS"), trip, "GPS"),
      file.path(new_folder, "Aeth", new_name("AE33"))
    )
    neph <- convert_neph(
      find_trip_file(file.path(old_folder, "Neph"), trip, "Aurora"),
      file.path(new_folder, "Neph", new_name("NEPH"))
    )
    message(
      "Trip ",
      trip,
      ": ",
      aeth[["readings"]],
      " Aethalometer readings (",
      round(100 * aeth[["with_gps"]] / aeth[["readings"]], 1),
      "% with a GPS position), ",
      neph[["readings"]],
      " Nephelometer readings. Incomplete lines left out: ",
      aeth[["dropped"]] + neph[["dropped"]],
      "."
    )
  }
}

folders <- commandArgs(trailingOnly = TRUE)
if (length(folders) != 2) {
  stop("Give the folder to convert and a new folder for the converted copies.")
}
convert_folder(folders[1], folders[2])
