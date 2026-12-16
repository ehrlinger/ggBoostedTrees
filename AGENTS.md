# ggBoostedTrees

Graphics for longitudinal boosted-tree models. Constructors named
`gg_boost_*()` extract tidy, testable figure data; `autoplot()` methods
render that data. Keep extraction separate from rendering so another
model backend can be added without changing the plotting layer.

## Definition of done

- `devtools::test()` passes.
- `devtools::check()` has zero errors, warnings, and notes.
- [`lintr::lint_package()`](https://lintr.r-lib.org/reference/lint.html)
  returns zero lints.
- Run `devtools::document()` after roxygen changes and commit generated
  `man/` and `NAMESPACE` changes.
- A plot change includes assertions on the extracted data, not only a
  smoke test that a ggplot object exists.

## Automated gates

Package checks are Linux-first. A pull request runs Ubuntu release, the
only required check leg. A push to `main` adds macOS release and Ubuntu
oldrel. The weekly sweep (Mondays) and a manual `workflow_dispatch` add
Windows release and Ubuntu devel. The repository also runs manual
checks, coverage, lint, pkgdown, and the family house-style check. The
pkgdown site deploys from `main`; a GitHub Release must not redeploy an
older tagged site.

## Package rules

- `boostmtree` is the primary backend. `BoostMLR` support is
  deliberately partial and must remain explicit in documentation and
  method errors.
- Validate model-specific fields in extractors. Renderers consume the
  stable extracted object and must not reach back into a fitted model.
- Keep examples and tests synthetic. Do not add clinical data or
  identifiers.
- The `boostmtree` remote is pinned in `DESCRIPTION`; do not relax or
  remove that pin without verifying the supported object contract.
- **A file this package copies into a study for the analyst to edit
  carries a stamp:** a comment, in the file’s own syntax, naming this
  package, its version and the sha256 of the text copied, as
  hvtiRtemplates’ jobs carry
  `<!-- hvtiRtemplates: <template> <version> sha256:<hash> -->` (in an R
  file, `# ggBoostedTrees: <file> <version> sha256:<hash>`). Keep every
  text the package has shipped, as hvtiRtemplates’
  `inst/extdata/template-history.rds` does (rebuilt by
  `dev/template-history/build.R` at every bump), so an upgrade can find
  the base the analyst started from. Output the package generates,
  rather than text it copies, needs none. Code called at render time
  needs no stamp: `renv.lock` keeps the installed commit (or the CRAN
  version), and the run record keeps the package versions and the
  lockfile’s hash.

## Git and versioning

- Never push directly to `main`. Use a branch and pull request.
- Versions use three numeric components. Patch bumps are the default;
  minor and major bumps are maintainer decisions.
- A shipped change gets a NEWS entry, written to a file of its own,
  `news/<branch>.md` (`/` in the branch name replaced by `-`): the
  bullets exactly as they will read in `NEWS.md`, no heading. Do not
  edit `NEWS.md` itself; two open pull requests would conflict there.
  The `news-fragment` job in `lint.yaml` fails a shipping change with no
  fragment.
- Name the version when preparing the release, not once per pull
  request: move `Version:` in `DESCRIPTION`, then run
  `python3 .github/scripts/news.py collect`, which files the fragments
  under that version’s heading in merge order and deletes them.
- Do not force-push release tags. A GitHub Release must point at the
  tested commit already on `main`.

## Change discipline

Make the smallest change that satisfies the stated behavior. Avoid
unrelated refactoring, preserve the constructor/renderer boundary, and
use tests as the completion criterion.
