# To do

## Open Questions

### Should the night map's legend use night trips only?

On the "Night trips" map, the concentrations in the legend are calculated from
all trips, including daytime ones (`pm25_convert` in `reactive_conversions.R`).
This may be deliberate. Check with someone who knows the method.

For example, in the converted 2017 files, where 7 of the 9 trips in each
community are at night (calculated 2026-12-23, PM2.5 estimates in μg/m³):

| Community | Z score | Legend now (all trips) | Night trips only |
| --- | --- | --- | --- |
| Pemberton | 0 | 9.4 | 9.9 |
| Pemberton | 1.5 | 35.9 | 42.6 |
| Whistler | 0 | 7.5 | 7.9 |
| Whistler | 1.5 | 18.6 | 20.5 |

The daytime trips were cleaner, so the legend reads too low for the night map,
mostly at the high end. The difference would be larger with more daytime trips.
Options:

- Use night trips only for the night map's legend. It would then match the trips
  on the map.
- Keep using all trips. The legend is then the same on both maps, but it doesn't
  describe the night trips exactly.

### Should the maps allow for the lag between the two instruments?

Peaks in the Nephelometer readings come later than the matching peaks in the
Aethalometer readings. The app matches both to GPS positions by the exact
second, so high spots could be in the wrong place on at least one of the maps.
At 30 km/h, 75 seconds is about 600 m.

Estimated lag for each trip, from the best correlation between the two
instruments (2026-12-23):

| Community | Lowest | Median | Highest |
| --- | --- | --- | --- |
| Golden (2018) | 12 s | 24 s | 39 s |
| Pemberton (2017) | 18 s | 72 s | 120 s |
| Whistler (2017) | 24 s | 75 s | 204 s |

These are rough estimates, and some of the correlations are weak. The cause
could be clocks that don't agree, or one instrument responding more slowly. It
isn't known which instrument is off, and the clock of the separate GPS used in
2017 couldn't be checked. Ask someone who knows the equipment.

### Who should own the Mapbox account?

The map background uses a public access token tied to one person's Mapbox
account (`map_details` in `reactive_spatial.R`). If that account or token is
removed, the background stops loading. Consider a shared account.

## Tasks

- [x] Replace the outdated `+init=epsg:` codes in `reactive_spatial.R`, which
  cause a deprecation warning.
- [x] Check the app in a browser on R 4.6.2 with the new packages. Tested on
  2026-12-23 with the Golden data in headless Chromium:
  - [x] The map displays correctly.
  - [x] The PNG and PDF downloads work. Both failed at first, for two reasons:
    - PhantomJS can't read the OpenSSL 3 settings file on newer Linux systems.
    - Pandoc wasn't found when the app was started from a terminal.
- [x] Replace PhantomJS, which is no longer maintained. The map downloads are now
  drawn in R with `maptiles` and `ggplot2` (`reactive_download.R`), so they
  don't need PhantomJS, pandoc or a web browser. `webshot2` was considered, but
  it needs Chrome, which may need a paid plan on Posit Connect Cloud.
- [x] Make it clearer on the Maps tab when a fixed site has no value or isn't
  shown:
  - [x] A site within the data range, but in a map cell with no data, has "NA"
    in the legend (`leaflet_trip_map` in `reactive_spatial.R`). Use wording such
    as "no data at this location".
  - [x] A site outside the data range is left off the map, but the reason only
    shows on the Documentation tab. Show it on the Maps tab too.
- [x] Add a way to clear uploaded files, such as a "Clear files" button. At the
  moment, the only ways are to upload different files or reload the page. This
  affects all three upload boxes in `app.R`.

## Deployment to Posit Connect Cloud

- [ ] Decide who should own the Mapbox account (see the open question above).
- [ ] Push the latest commits to GitHub, if deploying from there.
- [ ] Check that Connect Cloud accepts R 4.6.2, the version in `renv.lock`. On
  2026-12-23, its
  [documentation](https://docs.posit.co/connect-cloud/user/platform/r.html)
  listed support up to 4.6.0. If 4.6.2 fails, switch the project to 4.6.0.
- [ ] Deploy using `renv.lock`. Don't add a `manifest.json` to the root of the
  repository, because Connect Cloud would then ignore `renv.lock`. The one in
  `legacy/` is from the 2022 deployment.
- [ ] Test the deployed app:
  - [ ] A full set of trips uploads and maps without running out of memory.
  - [ ] The PNG and PDF downloads work, and their fonts look right.

## Code Review Findings

From a review of the whole project on 2026-12-18. All of these problems were
there before the R upgrade. Ticked findings are fixed; line numbers are from
the review. Findings marked "not tested" come from reading the code only.

### Wrong or misleading results

- [x] **Trips are matched by row position, not trip number**
  (`reactive_load_clean.R`, line 275). If `TripList.csv` skips a number or is
  out of order, trips get the wrong times or disappear from the map.
  Fix: use the Trip column. *Not tested.*
- [x] **File names such as `Trip01_AE33_...` are accepted but never matched**
  (`reactive_load_clean.R`, lines 37 and 215). The trip is left out without a
  warning. Fix: make the name check stricter, and list any files and trips that
  don't match.
- [ ] **Legend concentrations don't match the Z scores when a latitude or
  longitude filter is on** (`reactive_conversions.R`, lines 40 and 52). Z scores
  are calculated before filtering, but the legend's mean and SD after it.
  Decide which is intended, along with the night map legend question above.

  Confirmed on 2026-12-23. The same colour stands for a different concentration
  when a filter is on. For example, with Delta C for all eight Golden trips:

  | Filter | Legend value at Z = 0 | Mean Z score of the readings left |
  | --- | --- | --- |
  | None | 1.17 μg/m³ | 0.00 |
  | Latitude 51.30 or more | 0.79 μg/m³ | -0.29 |
  | Latitude 51.30 or less | 1.58 μg/m³ | 0.22 |

  The fixed site's concentration is affected in the same way. Options:

  - Use all the data for the legend. Colours mean the same concentration with or
    without a filter, and the filter only hides part of the map. This is the
    simpler fix.
  - Calculate the Z scores from the filtered data too. Colours then show what is
    high or low within the filtered area. This suits leaving out something
    unrelated, such as the highway drive to Pemberton.

  The choice depends on whether the filters are meant to hide part of the map,
  or to remove readings that shouldn't count.

- [x] **Trips with no Nephelometer data count towards the 75% coverage rule**
  (`reactive_spatial.R`, line 128). The PM2.5 map can lose cells, or fail if
  many trips have no file. Fix: count only trips with data for the mapped
  variable.
- [x] **Old Nephelometer files can be used while the upload box looks empty**
  (`app.R`, line 240). This can happen after unticking and re-ticking the
  Nephelometer box. Fix: hide the upload box instead of recreating it.
- [x] **The fixed site stays on the map after its box is unticked**
  (`reactive_spatial.R`, lines 187 and 309). Fix: also check
  `input$include_fixed_site`.
- [x] **A fixed site outside the data range is still mapped**, with "NA" in the
  legend (`reactive_spatial.R`, line 398). Fix: leave out the marker when the
  coordinates are invalid.
- [x] **Downloaded maps can have a missing or wrong variable name**
  (`app.R`, lines 334 and 355). Without Nephelometer data, the name is
  `Golden_Map__AllTrips.png`. Fix: use the same variable check as the map.
- [x] **Readings are dropped when the GPS position is on a whole minute**
  (`reactive_load_clean.R`, lines 198 and 203). This affects 9 of 66,652
  readings in the Golden data. Fix: calculate degrees and minutes from the
  absolute value of the number, then apply the sign.

### Errors that stop the map

- [x] **Trips that end at 06:00 or later the next day fail**
  (`reactive_load_clean.R`, line 283). Also, a trip from 01:00 to 03:00 is
  treated as 26 hours long. Fix: add a day only when the end is before the
  start.
- [x] **A trip with negative readings but no zero or positive ones fails**
  (`func_clean.R`, line 39). Fix: set those readings to NA.
- [x] **A blank Start or End time in `TripList.csv` fails**
  (`reactive_load_clean.R`, line 280). The file is still reported as "Uploaded
  correctly." Fix: check the times on upload and show a clear message.
- [x] **"Night trips" fails when there are no night trips**
  (`reactive_spatial.R`, line 121). Fix: show a clear message.
- [x] **Aethalometer files without GPS columns give an unclear error**
  (`reactive_load_clean.R`, line 67). Fix: check for 82 columns and name the
  file that has the problem.
- [x] **A map downloaded before the on-screen map has loaded may be blank**
  (`reactive_spatial.R`, line 446). Fix: use the default centre and zoom until
  the map is ready.

## Resolved Questions

### What should the latitude and longitude filters start at?

**Decision (2026-12-23):** empty. A filter is ignored until it has a value.
Before, the boxes started at 0, so ticking the maximum latitude or minimum
longitude filter removed all data for BC.

### Should "Night" in the trip list be case-sensitive?

**Decision (2026-12-23):** no. Any capitalization of "Night" and "Day" is
accepted in the Night/Day column of `TripList.csv` (`in_trip_list` in
`reactive_load_clean.R`). Trips with any other entry, or a blank, are listed in
a note when the file is uploaded, and are left out of the "Night trips" map.

### Which coordinate conversion should the app use after the upgrade?

**Decision (2026-12-18):** use the standard conversion between WGS84 and NAD83,
as the 2022 version did. `app.R` now turns off PROJ's grid downloads with
`sf::sf_proj_network(FALSE)`.

**Problem:** on R 4.6.2 with current packages, 10 of 15 test cases matched the
2022 version. The 5 for Golden differed slightly, with up to 5.7% of map cells
changing colour.

**Cause:** loading `raster` turns on downloads of regional correction grids.
PROJ then applied a grid meant for Alberta (`ca_nrc_ABCSRSV4.tif`) to Golden,
which is in BC but inside the grid's rectangle. This moved a test point near
Golden by about half a metre.

**Why the standard conversion:**

- It is valid for all of Canada (stated accuracy 4 m), and treats every
  community the same way.
- It doesn't depend on a download, so results are the same on every computer.

It isn't exact: in BC the two systems differ by roughly 1 to 1.5 m. That is
small compared with the map cells (about 33 m) and normal GPS error.

**Result:** all 15 cases now match the 2022 version to within one part in a
million.
