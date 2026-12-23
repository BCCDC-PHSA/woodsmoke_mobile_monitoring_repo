# Environment setup

How to set up your computer to work on this project. The system commands are
for Ubuntu/Debian; on other systems, install the equivalents.

## 1. Clone the repository

```bash
git clone git@github.com:BCCDC-PHSA/woodsmoke_mobile_monitoring_repo.git
cd woodsmoke_mobile_monitoring_repo
```

The `test_data/` folder is ignored by Git, so it isn't included in the clone.

## 2. Install R and the system libraries

Install [R](https://cran.r-project.org/) 4.6.2, the version the project uses.
[rig](https://github.com/r-lib/rig) can install it alongside other versions.
Then install pandoc, which the app needs to save maps, and the libraries that
the spatial and graphics packages need:

```bash
sudo apt update
sudo apt install build-essential libgdal-dev libgeos-dev libproj-dev \
  libudunits2-dev libcairo2-dev libxt-dev libcurl4-openssl-dev libssl-dev \
  libxml2-dev libfontconfig1-dev libfreetype6-dev libharfbuzz-dev \
  libfribidi-dev libpng-dev libtiff-dev libjpeg-dev pandoc
```

## 3. Install the R packages

The project uses [renv](https://rstudio.github.io/renv/) to give everyone the
same package versions, which are listed in `renv.lock`. Start R in the root of
the repository. The first time, renv installs itself. Then run:

```r
renv::restore()
```

This installs the packages into a library used only by this project.

The app uses PhantomJS to save maps as images. If it's missing, `app.R`
installs it the first time the app starts.

## 4. Install the R formatter and linter

The project formats R code with [Air](https://posit-dev.github.io/air/) and
lints it with [lintr](https://lintr.r-lib.org/). Install Air:

```bash
curl -LsSf \
  https://github.com/posit-dev/air/releases/latest/download/air-installer.sh \
  | sh
```

lintr is installed with the other R packages in step 3.

Run both from the root of the repository before committing R changes:

```bash
air format .
Rscript -e 'lintr::lint_dir()'
```

The settings are in `air.toml` and `.lintr`.

## 5. Install the Markdown linter

The project uses
[markdownlint-cli2](https://github.com/DavidAnson/markdownlint-cli2). It needs
[Node.js](https://nodejs.org/) 22 or later:

```bash
npm install -g markdownlint-cli2
```

Run it from the root of the repository before committing Markdown changes:

```bash
markdownlint-cli2
```

The settings are in `.markdownlint-cli2.jsonc`.

## 6. Run the app

From the root of the repository:

```bash
Rscript -e 'shiny::runApp(launch.browser = TRUE)'
```
