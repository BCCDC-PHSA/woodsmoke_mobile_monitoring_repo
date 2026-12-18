# To do

## Open Questions

### Should the night map's legend use night trips only?

On the "Night trips" map, the concentrations in the legend are calculated from
all trips, including daytime ones (`pm25_convert` in `reactive_conversions.R`).
This may be deliberate. Check with someone who knows the method.

### What should the latitude and longitude filters start at?

The filter boxes start at 0. Ticking the maximum latitude or minimum longitude
filter therefore removes all data for BC until a real value is entered.
Options include starting with an empty box and ignoring the filter until it has
a value, or starting at the limits of the uploaded data.

### Who should own the Mapbox account?

The map background uses a public access token tied to one person's Mapbox
account (`mapbox_url` in `reactive_spatial.R`). If that account or token is
removed, the background stops loading. Consider a shared account.

## Tasks

- [ ] Replace the outdated `+init=epsg:` codes in `reactive_spatial.R`, which
  cause a deprecation warning.
- [ ] Check the app in a browser on R 4.6.2 with the new packages:
  - [ ] The map displays correctly.
  - [ ] The PNG download works.
  - [ ] The PDF download works. Both downloads rely on PhantomJS, which is no
    longer maintained.

## Resolved Questions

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
