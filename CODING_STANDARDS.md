# Coding standards

Only the standards that no linter or formatter enforces.

- **Terms.** Use the terms of `GLOSSARY.md` in names, tests and docs.
- **Reference values come from an independent source.** Save them in the repo, together with the
  script that fetched them, the source, the units and the rounding. Do not calculate an expected
  value with the code that is under test.
- **Tests do not use the network.** Only `scripts/fetch-reference-data.py` does.
- **An accuracy limit is a decision of the project owner.** If a value is over the limit, find the
  cause. Do not increase the limit, remove the case or change the reference value.
- **A missing event is a normal value.** Compare it as "no event". Do not skip it, and do not
  remove reference rows before the comparison.
- **"No event" is not an error.** For Astronomy Engine, only `ASTRO_SEARCH_FAILURE` means "no
  event". Each other status that is not `ASTRO_SUCCESS` is an error, so make the test fail.
- **Outside source code stays unmodified**, unless the project owner approves a change. Keep it in
  its own package, with its license and an `ORIGIN.md` that gives the release, the commit and the
  checksums. Mark each approved change with a comment in the source and describe it in `ORIGIN.md`.
- **`scripts/ci.sh` is the one source of truth for checks.** The GitHub workflow only calls it.
  Pin each GitHub Action to a commit.
  It must show each check that a system skips.
- **The Sky Report has the rules.** A screen or a widget shows only values of a Sky Report. If it
  must compare times or heights to know what to say, that rule goes into the Sky Report.
- **All automatic tests use the Sky Report.** Do not test its internal types, and do not add UI
  tests. Check screens by hand in the simulator.
- **The time zone of times on the screen** comes from `.environment(\.timeZone, report.timeZone)`.
  `Text` ignores the time zone of a date format, and then shows the time of the phone.
- **Build settings are only in `Config/*.xcconfig`**, not in the project file.
- **User text is in `Localizable.xcstrings`**, with a comment for the translator.
