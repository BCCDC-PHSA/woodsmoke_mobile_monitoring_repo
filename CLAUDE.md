# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code)
when working with code in this repository.

- Don't edit CLAUDE.md without asking first.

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
