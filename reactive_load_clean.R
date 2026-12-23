# These reactive conductors load and clean the data input to the fileInputs on the UI

# Combine a trip's date with a time of day from TripList.csv
trip_time <- function(date, time) {
  as.POSIXct(paste(date, time), format = "%Y-%m-%d %H:%M")
}

# Get the names of uploaded files that don't start with
# Trip<number>_<instrument>_YYYYMMDD
bad_file_names <- function(file_names, instrument) {
  pattern <- paste0("^Trip[1-9][0-9]*_", instrument, "_20[0-9]{6}")
  file_names[!grepl(pattern, file_names)]
}

# Describe any uploaded files without a trip in TripList.csv, and trips without
# a file
unmatched_trips_note <- function(file_names, instrument) {
  # Problems with the trip list itself are reported in its own section
  trip_list <- tryCatch(in_trip_list(), error = function(e) NULL)
  if (is.null(trip_list)) {
    return("")
  }

  file_trips <- sub("^Trip([0-9]+)_.*", "\\1", file_names)
  extra_files <- file_names[!file_trips %in% trip_list$Trip]
  missing_trips <- setdiff(trip_list$Trip, file_trips)

  paste0(
    if (length(extra_files) > 0) {
      paste0(
        " Not used, because the trip is not in TripList.csv: ",
        paste(extra_files, collapse = ", "),
        "."
      )
    },
    if (length(missing_trips) > 0) {
      paste0(
        " No ",
        instrument,
        " file for trip(s): ",
        paste(missing_trips, collapse = ", "),
        "."
      )
    }
  )
}

# Describe any trips that aren't marked as Night or Day in TripList.csv
night_day_note <- function(trip_list) {
  entries <- trip_list$`Night/Day`
  bad <- !entries %in% c("Night", "Day")
  if (!any(bad)) {
    return("")
  }

  paste0(
    " Check the Night/Day column. These trips aren't marked Night or Day, so",
    " they are left out of the \"Night trips\" map: ",
    paste0(
      "trip ",
      trip_list$Trip[bad],
      " (",
      ifelse(is.na(entries[bad]), "blank", entries[bad]),
      ")",
      collapse = ", "
    ),
    "."
  )
}

in_trip_list <- reactive({
  inFile <- input$trip_list

  req(inFile)

  trip_data <- read_csv(
    file = inFile$datapath,
    col_types = cols(Date = col_date(format = "%m/%d/%Y"))
  )

  validate(
    need(
      all(
        c("Trip", "Date", "Community", "Night/Day", "Start", "End") %in%
          names(trip_data)
      ) !=
        F,
      "Trip list .csv file does not have the necessary columns."
    ),
    need(
      all(grepl("20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]", trip_data$Date)) == T,
      "Check date format in TripList.csv. The Date column must be formatted as MM/DD/YYYY."
    ),
    need(
      all(grepl("^[1-9][0-9]*$", trip_data$Trip)) &&
        !anyDuplicated(trip_data$Trip),
      "The Trip column in TripList.csv must have a different whole number for each trip, such as 1, 2, 3."
    )
  )

  bad_times <- is.na(trip_time(trip_data$Date, trip_data$Start)) |
    is.na(trip_time(trip_data$Date, trip_data$End))
  validate(
    need(
      !any(bad_times),
      paste0(
        "Check the Start and End times in TripList.csv. They are blank or not formatted as HH:MM for trip(s): ",
        paste(trip_data$Trip[bad_times], collapse = ", "),
        "."
      )
    )
  )

  # Accept any capitalization of Night and Day, such as "night" or "NIGHT"
  trip_data %>%
    mutate(`Night/Day` = str_to_title(`Night/Day`))
})

in_aeth_data <- reactive({
  inFile <- input$AETH_data

  req(inFile)
  bad_names <- bad_file_names(inFile[["name"]], "AE33")
  validate(
    need(
      length(bad_names) == 0,
      paste0(
        "Aethalometer file names must start like Trip1_AE33_YYYYMMDD, with no zeros before the trip number. Check: ",
        paste(bad_names, collapse = ", ")
      )
    )
  )

  aeth_data <- map(
    1:nrow(inFile),
    ~ read.table(
      file = inFile[[.x, "datapath"]],
      header = F,
      skip = 6,
      fill = T,
      stringsAsFactors = F
    )
  )
  names(aeth_data) <- inFile[["name"]]

  wrong_columns <- names(aeth_data)[map_int(aeth_data, ncol) != 82]
  validate(
    need(
      length(wrong_columns) == 0,
      paste0(
        "Aethalometer files must have 82 columns, including the GPS columns. Check: ",
        paste(wrong_columns, collapse = ", ")
      )
    )
  )

  aeth_data <- aeth_data %>%
    map(
      setNames,
      nm = c(
        'Date(yyyy/MM/dd)',
        'Time(hh:mm:ss)',
        'Timebase',
        'RefCh1',
        'Sen1Ch1',
        'Sen2Ch1',
        'RefCh2',
        'Sen1Ch2',
        'Sen2Ch2',
        'RefCh3',
        'Sen1Ch3',
        'Sen2Ch3',
        'RefCh4',
        'Sen1Ch4',
        'Sen2Ch4',
        'RefCh5',
        'Sen1Ch5',
        'Sen2Ch5',
        'RefCh6',
        'Sen1Ch6',
        'Sen2Ch6',
        'RefCh7',
        'Sen1Ch7',
        'Sen2Ch7',
        'Flow1',
        'Flow2',
        'FlowC',
        'Pressure(Pa)',
        'Temperature(°C)',
        'BB(%)',
        'ContTemp',
        'SupplyTemp',
        'Status',
        'ContStatus',
        'DetectStatus',
        'LedStatus',
        'ValveStatus',
        'LedTemp',
        'BC11',
        'BC12',
        'BC1',
        'BC21',
        'BC22',
        'BC2',
        'BC31',
        'BC32',
        'BC3',
        'BC41',
        'BC42',
        'BC4',
        'BC51',
        'BC52',
        'BC5',
        'BC61',
        'BC62',
        'BC6',
        'BC71',
        'BC72',
        'BC7',
        'K1',
        'K2',
        'K3',
        'K4',
        'K5',
        'K6',
        'K7',
        'TapeAdvCount',
        'X1',
        'X2',
        'X3',
        'Time(UTC)',
        'Latitude',
        'NS',
        'Longitude',
        'EW',
        'FixQuality',
        'NoSatellites',
        'HDOP',
        'Altitude',
        'M1',
        'H_WGS84',
        'M2'
      )
    ) %>%
    map2(
      names(aeth_data),
      ~ mutate(
        .x,
        Trip = paste(
          str_split_fixed(.y, "_|\\.", n = 4)[1, 1:2],
          collapse = "_"
        )
      )
    ) %>%
    # Remove any rows that have NA for latitude and longitude - solves Golden Trip2 problem and
    # can't use those rows anyway.
    map(~ filter(.x, !(is.na(Latitude) & is.na(Longitude)))) %>%
    map(~ mutate(.x, Altitude = as.numeric(Altitude))) %>%
    map(
      ~ select(
        .x,
        Date = `Date(yyyy/MM/dd)`,
        Time = `Time(hh:mm:ss)`,
        UV_C = BC1,
        BC = BC6,
        Latitude,
        NS,
        Longitude,
        EW,
        Altitude,
        Trip
      )
    ) %>%
    bind_rows() %>%
    # remove rows in which all columns are NA
    filter(rowSums(is.na(.)) != ncol(.) - 1) %>%
    # convert readings to ug/m3 rather than ng/m3
    mutate(
      DateTime = paste(Date, Time),
      DateTime = as.POSIXct(DateTime, format = "%Y/%m/%d %H:%M:%S"),
      UV_C = ifelse(UV_C == 0, NA, UV_C),
      BC = ifelse(BC == 0, NA, BC),
      deltaC = UV_C - BC,
      UV_C = UV_C / 1000,
      BC = BC / 1000,
      deltaC = deltaC / 1000,
      # GPS positions are degrees and minutes together (5117.7983 is 51 degrees,
      # 17.7983 minutes). The GPS records 0 when it has no position.
      Latitude = na_if(Latitude, 0),
      Longitude = na_if(Longitude, 0),
      Latitude = Latitude %/% 100 + (Latitude %% 100) / 60,
      Latitude = ifelse(!is.na(NS) & NS == "S", -Latitude, Latitude),
      Longitude = Longitude %/% 100 + (Longitude %% 100) / 60,
      # Treat longitudes as west unless they are marked as east
      Longitude = ifelse(!is.na(EW) & EW == "E", Longitude, -Longitude)
    ) %>%
    select(DateTime, Latitude, Longitude, Altitude, UV_C, BC, deltaC, Trip)
})

in_neph_data <- reactive({
  req(input$include_NEPH)
  inFile <- input$NEPH_data

  req(inFile)
  bad_names <- bad_file_names(inFile[["name"]], "NEPH")
  validate(
    need(
      length(bad_names) == 0,
      paste0(
        "Nephelometer file names must start like Trip1_NEPH_YYYYMMDD, with no zeros before the trip number. Check: ",
        paste(bad_names, collapse = ", ")
      )
    )
  )

  neph_data <- map(
    1:nrow(inFile),
    ~ read_delim(
      file = inFile[[.x, "datapath"]],
      delim = ",",
      col_names = F,
      col_types = cols(.default = "n", X1 = "c")
    )
  )
  names(neph_data) <- inFile[["name"]]

  neph_data <- neph_data %>%
    map2(
      names(neph_data),
      ~ mutate(
        .x,
        Trip = paste(
          str_split_fixed(.y, "_|\\.", n = 4)[1, 1:2],
          collapse = "_"
        )
      )
    ) %>%
    bind_rows() %>%
    rename(
      DateTime = X1,
      Bscat = X2,
      SampleT = X3,
      EnclosureT = X4,
      RH = X5,
      Pressure = X6
    ) %>%
    mutate(
      DateTime = as.POSIXct(DateTime, format = "%Y-%m-%d %H:%M:%S"),
      Bscat = as.numeric(ifelse(Bscat == 0, NA, Bscat))
    ) %>%
    select(DateTime, Bscat, SampleT, EnclosureT, RH, Pressure, Trip)
})

# this reactive conductor cleans and combines all of the data for all trips together into dataframe

all_trip_data <- reactive({
  trip_df <- list()

  for (i in 1:nrow(in_trip_list())) {
    current_info <- in_trip_list()[i, ]
    trip <- paste0("Trip", current_info$Trip)

    # Extract Trip Times and convert to POSIXct, adding a day if the trip ends
    # after midnight
    start.time <- trip_time(current_info$Date, current_info$Start)
    end.time <- trip_time(current_info$Date, current_info$End)
    if (end.time < start.time) {
      end.time <- end.time + 86400
    }

    # Create expected length time sequence
    current_trip_df <- data.frame(seq.POSIXt(start.time, end.time, 1))
    colnames(current_trip_df) <- "DateTime"

    # Add column with TripCode
    current_trip_df$Trip <- trip

    # Merge the various datasets for this trip
    current_aeth <- filter(in_aeth_data(), Trip == paste0(trip, "_AE33")) %>%
      select(-Trip)
    current_trip_df <- merge(
      current_trip_df,
      current_aeth,
      by = "DateTime",
      all.x = T
    )

    if (input$include_NEPH) {
      current_neph <- filter(in_neph_data(), Trip == paste0(trip, "_NEPH")) %>%
        select(-Trip)
      current_trip_df <- merge(
        current_trip_df,
        current_neph,
        by = "DateTime",
        all.x = T
      )
    }

    trip_df[[i]] <- current_trip_df
  }

  if (input$include_NEPH) {
    trip_df <- bind_rows(trip_df) %>%
      DF.Replace.DC.Negatives(Max.Distance = 30) %>%
      DF.Replace.Bscat.Negatives(Max.Distance = 30) %>%
      select(
        DateTime,
        Trip,
        Latitude,
        Longitude,
        Bscat,
        deltaC,
        BS.CP,
        DC.CP
      ) %>%
      mutate(
        BS.log = log(BS.CP),
        BS.log = ifelse(!is.finite(BS.log), NA, BS.log),
        DC.log = log(DC.CP),
        DC.log = ifelse(!is.finite(DC.log), NA, DC.log)
      ) %>%
      group_by(Trip) %>%
      mutate(
        Z.BS.log = as.numeric(scale(BS.log, center = T, scale = T)),
        Z.DC.log = as.numeric(scale(DC.log, center = T, scale = T))
      )
  } else {
    trip_df <- bind_rows(trip_df) %>%
      DF.Replace.DC.Negatives(Max.Distance = 30) %>%
      select(DateTime, Trip, Latitude, Longitude, deltaC, DC.CP) %>%
      mutate(
        DC.log = log(DC.CP),
        DC.log = ifelse(!is.finite(DC.log), NA, DC.log)
      ) %>%
      group_by(Trip) %>%
      mutate(Z.DC.log = as.numeric(scale(DC.log, center = T, scale = T)))
  }

  # Remove entries with min/max lat/long if specified. A box that is ticked but
  # has no value yet is ignored.
  if (input$min_lat && isTruthy(input$min_lat_num)) {
    trip_df <- trip_df %>%
      filter(Latitude >= input$min_lat_num)
  }
  if (input$max_lat && isTruthy(input$max_lat_num)) {
    trip_df <- trip_df %>%
      filter(Latitude <= input$max_lat_num)
  }
  if (input$min_long && isTruthy(input$min_long_num)) {
    trip_df <- trip_df %>%
      filter(Longitude >= input$min_long_num)
  }
  if (input$max_long && isTruthy(input$max_long_num)) {
    trip_df <- trip_df %>%
      filter(Longitude <= input$max_long_num)
  }

  trip_df
})


# Reactive function to check fixed site latitude falls within the data
in_fs_lat <- reactive({
  req(input$include_fixed_site)
  inFile <- input$fixed_site_lat
  req(inFile)

  validate(
    need(
      between(
        inFile,
        min(in_aeth_data()[, 'Latitude'], na.rm = T),
        max(in_aeth_data()[, 'Latitude'], na.rm = T)
      ),
      "This latitude value is either outside the limits of the entered GPS data or in the incorrect format - please check value and formatting."
    )
  )

  fixed_site_lat <- inFile
})

# Reactive function to check fixed site longitude falls within the data
in_fs_long <- reactive({
  req(input$include_fixed_site)
  inFile <- input$fixed_site_long
  req(inFile)

  validate(
    need(
      between(
        inFile,
        min(in_aeth_data()[, 'Longitude'], na.rm = T),
        max(in_aeth_data()[, 'Longitude'], na.rm = T)
      ),
      "This longitude value is either outside the limits of the entered GPS data or in the incorrect format - please check value and formatting."
    )
  )

  fixed_site_long <- inFile
})
