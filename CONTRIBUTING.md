# Contribute to Yalda

Thank you for your help. Yalda has one maintainer, so small and clear changes are the easiest to review.

Follow the [Code of Conduct](CODE_OF_CONDUCT.md) in issues, pull requests (PRs) and comments.

## Before you start

- **Small fix**, such as a bug or a spelling mistake: open a PR directly.
- **Large work**, such as a new feature or a new screen: [open an issue](https://github.com/mohokh67/yalda/issues) first. Wait until the maintainer agrees with the idea, so that you do not build something that will not be merged.

[docs/SPEC.md](docs/SPEC.md) tells you what Yalda does and does not do. [docs/BACKLOG.md](docs/BACKLOG.md) lists the features for later versions.

## What you need

- **For the app:** a Mac with macOS 26 or later, and Xcode 26 or later.
- **For the packages only:** Linux with Swift 6.2 or later is sufficient. Linux can run the package tests and the format check, but it cannot build the app.

## Build and run

1. Fork the repository, and clone your fork.
2. Open `Yalda.xcodeproj` in Xcode.
3. Select the `Yalda` scheme and an iPhone simulator with iOS 26 or later.
4. Select **Product > Run**.

The simulator does not need a change in the settings. To run the app on your own iPhone, change two lines in [`Config/Yalda.xcconfig`](Config/Yalda.xcconfig):

- `APP_ID`: a bundle ID of your own. The bundle ID of the widgets and the App Group come from it.
- `DEVELOPMENT_TEAM`: the ID of your Apple Developer team.

Do not include these two changes in your PR.

## Make the change

- Follow [CODING_STANDARDS.md](CODING_STANDARDS.md). The "project owner" in that file is the maintainer.
- Use the terms in [GLOSSARY.md](GLOSSARY.md) in names, tests, texts and docs.
- See the code layout in [AGENTS.md](AGENTS.md). Xcode finds new files by itself, so do not add them to the project file.
- Do not add personal data, secrets or signing files, such as certificates, private keys and provisioning profiles.

Write commit messages in the [Conventional Commits](https://www.conventionalcommits.org/) format. The scope is optional. Two examples from this repository:

```text
fix(places): show the path to Location Services
docs: add MIT license
```

## Run the checks

Run this script before you open a PR:

```sh
scripts/ci.sh
```

It runs the tests of the two packages and checks the format of the Swift code. On a Mac, it also builds the app for the simulator. GitHub runs the same script on Linux and on a Mac. If you change the app or the widgets, run the script on a Mac.

To correct the format, run this command:

```sh
swift format --in-place --recursive Yalda YaldaWidget Shared Packages
```

The settings are in [.swift-format](.swift-format). GitHub uses the Swift version of Xcode 27.3, and another version can give other results.

The script also checks the scripts and the GitHub workflow, if `shellcheck` and `actionlint` are installed. To install them on a Mac, run `brew install shellcheck actionlint`.

If Xcode is not in `/Applications/Xcode.app`, set `DEVELOPER_DIR` to the `Contents/Developer` folder of your Xcode.

## Open a pull request

The `main` branch accepts changes only through a PR.

1. Make a branch in your fork.
2. Push your commits to it.
3. Open a **draft** PR to `main`. Tell what you changed and why. If there is an issue, add a link to it.
4. When the work is complete, select **Ready for review**.

GitHub runs the checks on your PR. The maintainer must approve each run for a PR from an outside contributor. Thus the checks do not start immediately.

## License

Yalda has the [MIT License](LICENSE). When you send a contribution, you agree that:

- your contribution has the same license
- the maintainer can publish it in the App Store as part of Yalda.
