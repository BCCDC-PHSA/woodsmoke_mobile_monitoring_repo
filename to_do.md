# To do

## Open Questions

### Which coordinate conversion should the app use after the upgrade?

The app runs on R 4.6.2 with current packages and no code changes. Compared
with the 2022 version, 10 of 15 test cases match. The other 5, all for Golden,
differ slightly:

| Community | Result | Map cells that change colour |
| --- | --- | --- |
| Pemberton | All 5 cases match | None |
| Whistler | All 5 cases match | None |
| Golden, PM2.5 | Small differences | 0.6% |
| Golden, Delta C | Small differences | 1.6% |
| Golden, Delta C with minimum latitude | Small differences | 5.7% |

**Cause:** the new packages convert GPS points (WGS84) to BC Albers (NAD83)
differently, which moves a test point near Golden by about half a metre. Some
readings then fall in a neighbouring map cell. Forcing the old conversion made
the two Golden cases tested (Delta C and PM2.5, all trips) match.

**Options:**

- **Keep the old conversion (recommended):** a small change in
  `reactive_spatial.R`. New Golden maps stay consistent with published ones.
- **Accept the new conversion:** no code change, but new Golden maps differ
  slightly from published ones.

Half a metre is small compared with the map cells (about 33 m) and normal GPS
error, so neither option is meaningfully more accurate.

**Once decided:** rerun the 15 cases, then create `renv.lock`.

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

- [ ] Check the app in a browser on R 4.6.2 with the new packages:
  - [ ] The map displays correctly.
  - [ ] The PNG download works.
  - [ ] The PDF download works. Both downloads rely on PhantomJS, which is no
    longer maintained.
