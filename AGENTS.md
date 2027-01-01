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
- `Yalda`: the app.
- `YaldaWidget`: the widgets. The app contains them, so a build of the app also builds them.
- `Shared`: the code and the texts that the app and the widgets use, such as the list of Places and the colors of the sky.
- `Config`: all build settings. The bundle IDs and the App Group come from `APP_ID` in `Yalda.xcconfig`.

Xcode finds new files in these folders by itself, so do not add them to `project.pbxproj`. The one exception is the `LICENSE` of Astronomy Engine: the package does not give it to the app, and the About screen shows it.

### Build and checks

Run `scripts/ci.sh`. It runs all checks at the same time, and GitHub Actions only installs tools and calls this script. Without `shellcheck` and `actionlint`, it skips two checks and says so. CI runs for each PR, also for a draft, and again after each push. For an outside contributor, the maintainer must approve each run first. It uses Linux (`ci`) and a Mac (`ci-mac`). Only the Mac builds the app. `CONTRIBUTING.md` has the command that corrects the format. For a command that needs Xcode, set `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`, because `xcode-select` can point to the Command Line Tools.

Read `CODING_STANDARDS.md` before you write code.
