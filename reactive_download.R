# These functions draw the maps for the download buttons. They are drawn in R,
# rather than from a screenshot of the map on the Maps tab, so that no web
# browser is needed on the computer running the app.

# Size of the downloaded map, in pixels at 96 pixels per inch
download_width <- 992
download_height <- 744

# Get the map background for an area, or NULL if it can't be downloaded
map_background <- function(area, tile_url, zoom) {
  tryCatch(
    maptiles::get_tiles(
      area,
      provider = maptiles::create_provider(
        name = "woodsmoke",
        url = tile_url,
        citation = "Mapbox, OpenStreetMap"
      ),
      zoom = zoom,
      crop = TRUE,
      project = FALSE
    ),
    error = function(e) {
      warning("Map background not downloaded: ", conditionMessage(e))
      NULL
    }
  )
}

# Draw the map at the same center and zoom as whatever the user has chosen in
# the viewing pane. The viewing pane has no center and zoom until its map has
# loaded. Until then, use the map's default view.
draw_map <- function(is_png) {
  details <- map_details()
  center <- if (is.null(input$map_center)) details else input$map_center
  zoom <- if (is.null(input$map_zoom)) details$zoom else input$map_zoom

  # Work in Web Mercator (EPSG:3857), as the background does. The whole world is
  # 256 pixels wide at zoom 0, and twice as wide at each zoom level after that.
  web_mercator <- sf::st_crs(3857)
  center_point <- sf::st_sfc(
    sf::st_point(c(center$lng, center$lat)),
    crs = 4326
  ) %>%
    sf::st_transform(web_mercator) %>%
    sf::st_coordinates()
  meters_per_pixel <- 2 * pi * 6378137 / 256 / 2^zoom
  x_limits <- center_point[1] + c(-0.5, 0.5) * download_width * meters_per_pixel
  y_limits <- center_point[2] +
    c(-0.5, 0.5) * download_height * meters_per_pixel

  # Position on the map, as a fraction of its width or height
  x_at <- function(fraction) x_limits[1] + fraction * diff(x_limits)
  y_at <- function(fraction) y_limits[1] + fraction * diff(y_limits)

  area <- sf::st_bbox(
    c(
      xmin = x_limits[1],
      ymin = y_limits[1],
      xmax = x_limits[2],
      ymax = y_limits[2]
    ),
    crs = web_mercator
  ) %>%
    sf::st_as_sfc() %>%
    sf::st_as_sf()
  background <- map_background(area, details$tile_url, zoom)

  cells <- sf::st_transform(sf::st_as_sf(trip_polygons()), web_mercator)
  bins <- levels(cells$Z_binned)
  text_color <- "grey30"
  box_color <- alpha("white", 0.85)

  map <- ggplot()

  if (!is.null(background)) {
    # The background has 2 pixels for each pixel of a .png file. Average them,
    # so that thin lines aren't broken up.
    if (is_png) {
      background <- terra::aggregate(background, 2, "mean", na.rm = TRUE)
    }
    edges <- as.vector(terra::ext(background))
    map <- map +
      annotation_raster(
        terra::as.array(background)[,, 1:3] / 255,
        edges[1],
        edges[2],
        edges[3],
        edges[4],
        interpolate = TRUE
      )
  }

  map <- map +
    geom_sf(
      data = cells,
      aes(fill = Z_binned),
      color = NA,
      alpha = details$opacity,
      show.legend = TRUE
    ) +
    scale_fill_manual(
      details$legend_title,
      values = setNames(details$colors, bins),
      labels = details$legend_labels,
      limits = bins
    )

  if (!is.null(details$site_label)) {
    site <- fixed_site_coords() %>%
      mutate(label = details$site_label) %>%
      sf::st_as_sf(coords = c("long", "lat"), crs = 4326) %>%
      sf::st_transform(web_mercator)
    map <- map +
      geom_sf(
        data = site,
        aes(shape = label),
        size = 4,
        stroke = 1.6,
        fill = NA
      ) +
      scale_shape_manual("Monitoring Station", values = 21) +
      guides(
        fill = guide_legend(order = 1, override.aes = list(shape = NA)),
        shape = guide_legend(order = 2, override.aes = list(fill = NA))
      )
  }

  map +
    annotate(
      "label",
      x = x_at(0.5),
      y = y_at(0.985),
      label = paste(details$title, collapse = "\n"),
      vjust = 1,
      fontface = "bold",
      size = 4.6,
      lineheight = 1.1,
      fill = box_color,
      border.colour = NA
    ) +
    annotate(
      "label",
      x = x_at(0.01),
      y = y_at(0.015),
      label = details$description,
      hjust = 0,
      vjust = 0,
      size = 3.4,
      color = text_color,
      fill = box_color,
      border.colour = NA
    ) +
    annotate(
      "label",
      x = x_at(1),
      y = y_at(0),
      label = "\u00A9 Mapbox \u00A9 OpenStreetMap",
      hjust = 1,
      vjust = 0,
      size = 2.6,
      color = text_color,
      fill = box_color,
      border.colour = NA
    ) +
    coord_sf(xlim = x_limits, ylim = y_limits, expand = FALSE, datum = NA) +
    # Text looks smaller in a .png file, so make it slightly larger
    theme_void(base_size = if (is_png) 12 else 10.5) +
    theme(
      panel.background = element_rect(fill = "#DDDDDD", color = NA),
      legend.position = "inside",
      legend.position.inside = c(0.99, 0.985),
      legend.justification = c(1, 1),
      legend.box.just = "right",
      legend.background = element_rect(fill = box_color, color = NA),
      legend.margin = margin(5, 7, 5, 7),
      legend.title = element_text(face = "bold", color = text_color),
      legend.text = element_text(color = text_color),
      legend.key = element_blank(),
      legend.key.size = unit(13, "pt"),
      legend.key.spacing.y = unit(0, "pt")
    )
}

save_map <- function(file, is_png) {
  ggsave(
    file,
    draw_map(is_png),
    device = if (is_png) "png" else cairo_pdf,
    width = download_width / 96,
    height = download_height / 96,
    dpi = 96,
    bg = "white"
  )
}
