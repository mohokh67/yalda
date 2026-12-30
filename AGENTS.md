## Agent skills

### Issue tracker

Issues are in GitHub Issues on `mohokh67/yalda`. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default labels, with no changes. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the root. See `docs/agents/domain.md`.

### Code layout

- `Packages/AstronomyEngine`: the C library, and its comparison with USNO and NASA.
- `Packages/SkyReports`: the Sky Report, the only source of Sun data for screens and widgets. It has no user interface and no network.
- `Yalda`: the app. Xcode finds new files in this folder by itself, so do not add them to `project.pbxproj`.
- `Config`: all build settings, also the bundle ID.

### Build and checks

Run `scripts/ci.sh`. It runs all checks at the same time, and GitHub Actions only calls this script. CI runs one time, when a draft PR becomes ready, to use few Actions minutes. It uses Linux, so only a Mac builds the app. For a command that needs Xcode, set `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`, because `xcode-select` can point to the Command Line Tools.

Read `CODING_STANDARDS.md` before you write code.
