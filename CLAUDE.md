# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code)
when working with code in this repository.

## Git rules

- Never automatically commit. Ask for permission.
- Never push to origin.
- Commit message:
  - Concise, one line.
  - Do not include Claude authorship.

## Markdown linting

- After editing Markdown files, run `markdownlint-cli2` from the
  repo root and fix any issues.
- Settings are in `.markdownlint-cli2.jsonc`. Don't change them without asking first.

## R formatting and linting

- After editing R files, run `air format .` from the repo root, then
  `Rscript -e 'lintr::lint_dir()'`.
- Fix lint issues in the code you changed. Leave existing issues elsewhere
  alone unless asked.
- Settings are in `air.toml` and `.lintr`. Don't change them without asking
  first.

## R packages (renv)

- The project uses renv with R 4.6.2. Run R from the repo root so that renv
  loads.
- Install packages with `renv::install()`, not `install.packages()`. Ask before
  adding, updating or removing a package.
- After a package change, check that the app still works, then run
  `renv::snapshot()`.
- `renv::snapshot()` records everything in the project library, so remove
  packages you only installed to try out.
- Don't edit `renv.lock` or `renv/activate.R` by hand.
