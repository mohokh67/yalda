# Coding standards

Only the standards that no linter or formatter enforces.

- **Terms.** Use the terms of `GLOSSARY.md` in names, tests and docs.
- **Reference values come from an independent source.** Save them in the repo, together with the
  script that fetched them, the source, the units and the rounding. Do not calculate an expected
  value with the code that is under test.
- **Tests do not use the network.** Only `scripts/fetch-reference-data.py` does.
- **An accuracy limit is a decision of the project owner.** If a value is over the limit, find the
  cause. Do not increase the limit, remove the case or change the reference value. If the owner set
  no limit, give the limit in the test a name and a reason, and list it as an assumption in the PR.
- **Find a reference value by its date and Place**, not by its position in the file.
- **A missing event is a normal value.** Compare it as "no event". Do not skip it, and do not
  remove reference rows before the comparison. Check the number of rows, so that an empty file or a
  loop that stops early does not pass.
- **"No event" is not an error.** For Astronomy Engine, only `ASTRO_SEARCH_FAILURE` means "no
  event". Each other status that is not `ASTRO_SUCCESS` is an error, so make the test fail.
- **Outside source code stays unmodified**, unless the project owner approves a change. Keep it in
  its own package, with its license and an `ORIGIN.md` that gives the release, the commit and the
  checksums. Mark each approved change with a comment in the source and describe it in `ORIGIN.md`.
- **`scripts/ci.sh` is the one source of truth for checks.** The GitHub workflow only
  installs tools and calls it.
  Pin each GitHub Action to a commit.
  It must show each check that a system skips, and a check must fail if the files that it checks are missing.
- **CI must report on each PR.** Do not limit its `pull_request` trigger to some types or paths. A
  required check that does not run blocks the merge, and a run by hand does not count.
- **The Sky Report has the rules.** A screen or a widget shows only values of a Sky Report. If it
  must compare times or heights to know what to say, that rule goes into the Sky Report.
- **Tests of Sun and Moon data use the Sky Report.** Do not test its internal types. Only the
  comparison with USNO and NASA uses Astronomy Engine directly. Do not add UI tests. Check screens
  by hand in the simulator.
- **Do not find rise, set or Twilight times with `Astronomy_SearchRiseSetEx` or
  `Astronomy_SearchAltitude`.** Near the poles, they miss events that are close together. Search
  between the lowest and the highest point, as `BodyCalculator` does. For the Moon, these points are
  not the moments when it is exactly north or south: in Tromsø they are up to 15 minutes apart. Test
  with short days and nights, and with days that start close to an event.
- **Get the times of Moon Phases from `MoonPhases`.** The times of `Astronomy_SearchMoonPhase` are
  about 40 s late, because it does not include the aberration of the Sun.
- **Do not find a Solar Eclipse at a Place with `Astronomy_SearchLocalSolarEclipse`.** It ignores an
  eclipse when the Sun is below the horizon at its start and at its end. On a short winter day, the Sun
  can be up between them. Use `EclipseCourse`, and test with an eclipse that starts or ends below the
  horizon.
- **Test a rule about Daylight close to the equator too**, such as in Quito and Kampala. The shortest
  Daylight is there months away from the Solstice.
- **Test the type of an eclipse a few kilometers from the edge of the total shadow**, on both sides. A
  small change in the radius of the Moon moves this edge by kilometers.
- **Measure each number that you write in a comment**, such as a longest time or a distance. Write it
  only if the reader needs it.
- **The time zone of times on the screen** comes from `.environment(\.timeZone, report.timeZone)`.
  `Text` ignores the time zone of a date format, and then shows the time of the phone.
- **A period can go across midnight.** `Date.IntervalFormatStyle` then adds the dates to the times.
  Do as `PeriodText` in `EventDates.swift` does, and check a Place where Golden Hour ends after
  midnight, such as Anchorage in June, and one where it starts after midnight, such as Utqiagvik in July.
- **Mark a time that is not on the day of the report**, such as "from 00:36, on the next day". It
  looks like a time of this day. The Sky Report says which periods need the mark.
- **A test does not skip a case because of the value under test.** Decide with the reference value
  if a check applies. A wrong value can else skip its own check. Also do not select the reference
  value with the value under test.
- **Build settings are only in `Config/*.xcconfig`**, not in the project file.
- **User text is in `Localizable.xcstrings`**, with a comment for the translator. If you use a text in
  a second location, change its comment, also the one in the code. Only the reason for a permission is in
  `Config/App.xcconfig`. Xcode includes it when it exports the texts for translation.
- **Each sentence about privacy in `AboutScreen` must be true for the code.** If the app or a widget sends or saves new
  data, correct the text in the same PR. Do not write that Apple gets "only" this data, because the code cannot prove it.
  Correct the same facts in `Shared/PrivacyInfo.xcprivacy` and in `docs/app-store`, where Apple and the users read them.
- **Show a license from its `LICENSE` file**, as `AboutScreen` does. Do not copy it into the texts of the app.
- **Colors that change with light and dark mode** are in `SkyColors` or `LightColors`, not in a view.
- **Check text next to a picture on a narrow screen too**: 375 points wide, 12-hour time, and the
  largest text size that is not an accessibility size. The largest size has a different layout, so it
  does not show words that break or times that are cut off.
- **Text on a color that changes** is white or black, the one with more contrast. Only this pair
  always has the 4.5:1 of WCAG AA. For text on a gradient, compare with the colors at both ends of
  the text, and select the colors so that one of the two fits both ends for each height of the Sun.
  Check steps of 0.01°, because the lowest contrast is between two rows of the color table. `skyInk` fits only the
  sky above `middleLocation`, so measure where the text ends. `horizonInk` fits only text on an arc with the `rise` of `normal`.
- **Count days from noon to noon.** In some time zones, for example in Santiago, a day can start at
  01:00. A difference between two midnights is then one day too small.
- **Round a time to the minute on the clock of the Place**, not to the minute in UTC. Before 1972, some
  clocks were not a full number of minutes from UTC, such as Kolkata in 1905.
- **Keep a date that the user selects as a `CalendarDate`**, not as a moment. A moment is a different
  date at a different Place.
- **Give the date picker of iOS a time zone without clock changes**, as `DatePickerScreen` does. With the time
  zone of the Place, it stops the app near a date that does not exist, such as in Apia in December 2011.
- **Test a rule about days with a day of 25 hours too**, and with a phone that is far from the Place. A day of
  23 hours, or a phone in London, does not find each mistake.
- **A text with "today", "tomorrow" or "now" needs a second version** for a Sky Report that is not Today.
- **Do not give the present moment to a view that calculates many Sky Reports.** The main screen changes
  each minute, and SwiftUI then calculates the view again. Give it a value that changes only with the day,
  as `HorizonScreen` does for `NextDays`.
- **Give VoiceOver full words** for a short unit, name or sign, such as "3 h 50 min", "Thu 31 Dec"
  or "+3 min 58 s".
  In a combined element, set the label on the view. The label of a `Text` inside a `Text` is lost.
- **Hide a shape in a combined element of a widget with `accessibilityHidden`**, such as the dot before Golden Hour.
  Without this, VoiceOver marks only the shape, and not the text next to it.
- **Combine a name and its value for VoiceOver on one stack.** If a `ViewBuilder` gives two views to
  `accessibilityElement(children: .combine)`, each view becomes an element of its own, and the value has no name.
- **Find a saved Place by the `id` of its `SavedPlace`**, never by its name or its position in the list. Two
  Places can have the same name, and Current Location can have none.
- **Only `CurrentLocationFinder.select()` asks for GPS permission.** Each other call works without a question.
- **Core Location can report an error after it gave a position**, for the same request. Ignore an error when no
  request is open, as `CurrentLocationFinder` does.
- **An answer can come some seconds later.** The user can swipe, delete or select a different Place in that
  time. A late answer must not change the Place on the screen, or bring back a Place that the user deleted. Check
  this also before you send data: the position of a Current Location that is not in the list must stay on the phone.
- **The color of the status bar text comes from `StatusBarInk`.** iOS selects it from the brightness behind it,
  but keeps the old color on a sky that is not clearly light or dark. Test with a swipe from a night sky to a
  sky at dawn, because a new start of the app does not show the fault.
- **A page next to the page on the screen is alive too.** It must not change the status bar, the date or what
  VoiceOver reads. Use `PlaceStore.isOnScreen`. VoiceOver reads a button in a `safeAreaBar` also when its page is hidden, so remove it.
- **A widget gets the moments of its entries from `SkyReport.outOfDateAt`.** Use `SkyReportTimeline` and `PlaceSelection`
  for each new widget. A widget does not calculate when it must change. If you add a value to the Sky Report that depends
  on the present moment, make `outOfDateAt` include the moment when it changes.
- **Start a test of `outOfDateAt` some minutes before the moment that you check.** The Illumination changes each 2 to 36
  hours, so with an earlier start the report is out of date before that moment.
- **Calculate the other days of a timeline one time for each day**, as `WeekTimeline` does, not one time for each entry. A
  timeline of 7 days can have more than 80 entries.
- **Keep a widget far below 30 seconds.** iOS draws all entries of a timeline at once, and stops a widget that needs more
  time. The widget then keeps its placeholder or its old entries, and iOS tries again an hour later. On iOS 26 a
  `ViewThatFits` takes about 12 times as long as on iOS 27, so give it only the sizes that can fit. If a widget is still slow,
  leave out the entries that it draws the same as the one before, as `WeekTimeline.looksTheSame` does. When you show a new
  value in that widget, add it there. Measure a Release build on an iOS 26 simulator: the messages of `chronod` with "reload:"
  show the time.
- **Only the app changes the list of Places.** A widget reads it. If both write, one of them can remove a Place that the
  other one added. A widget keeps the position that it finds under its own key, and `load()` puts it into the list.
- **Set a time limit when a widget waits for iOS**, such as for a position. With no answer, the widget must show what it
  knows, or it stays on its old entries.
- **Do not use `CLLocationManager.location` for Current Location.** It can be a position from before a flight, but the
  time zone is the present one of the phone.
- **Put the colors of the sky and the ground of a widget only in its `containerBackground`.** On a tinted or clear Home
  Screen, iOS removes the background and makes all other colors white, so text on a colored shape disappears. Show what is
  important with size and position, not only with a color. A picture with more than one color also becomes white, so make
  its dark parts transparent, as `MoonPicture` does.
- **Calculate the contrast of a widget with a lighter background too.** On the Home Screen of iOS 27, a layer of glass
  adds white to the background: about 13% at the top and 6% at the bottom. White text loses contrast, black text does not.
- **On the Lock Screen, bright can become dark.** iOS shows a widget there in one color. On a light wallpaper, white becomes
  dark gray and black disappears, and the widget cannot know it. So do not show with bright and dark what the user must know:
  draw only the lit side of the Moon, as `MoonPicture` does, and add a text or a number. Check it on a light and on a dark
  wallpaper.
- **Check the layout of a Lock Screen widget on the Lock Screen of the simulator.** iOS uses other text sizes there than in the
  app, and does not change them with the text size of the phone, so `FittingText` has no effect.
- **A time in a widget needs the Place and the time difference next to it**, as `PlaceName` shows them. If a size has no room
  for them, do not support it.
- **The user reads the name and the description of a widget for each of its sizes**, also when adding one to the Lock Screen. If
  they are not correct for a new size, make a new widget.
- **To test a new timeline in the simulator, install the app again.** iOS then asks each widget, also when the app is
  closed. After a change of the Place in the widget, iOS can show an old timeline from its cache.
- **Do not put a flexible frame around text in a `ViewThatFits` without `fixedSize` or a layout priority.** The view then
  fits, but its text is cut off. A stack can also give a column less room than `ViewThatFits` measured, so the columns of
  `WeekRow` have `fixedSize`. `ViewThatFits` ignores `minimumScaleFactor`, so one long text can make all the text small.
  Give that text more lines and an `idealWidth`. Check a widget at 148 points, the size on the smallest iPhone, with 12-hour time.
- **Keep all text of a Home Screen widget at least 12 points from each edge.** These widgets have no margins from iOS, so each
  layout sets its own: with a Place, with no Place, and the list for large text. Measure the gap in a picture, with the longest
  texts, such as "Waning Crescent" and "10:04 AM". Take the room from the sky or the Moon, and not from the size of the text.
- **A new Home Screen widget needs `normalLines()`, and a check on the Home Screen with a second language.** iOS makes each
  line of a widget 4 to 7 points higher when the preferred languages of the phone include one with a tall script, also when the
  app is in English. Use Urdu as the second language, because no other tested language has higher lines. `ImageRenderer` is not
  sufficient for this, because its lines are 2 points lower than on the Home Screen. If the app itself gets a language with a
  tall script, its text needs the higher lines, so this modifier and the height of the ground must change.
- **Select one or two columns with the horizontal size class**, never with the size or the name of a device. Accessibility
  text sizes always have one column, because this text needs the full width. Keep one `ScrollView` and one tree of views for
  both, with `AnyLayout`. An `if` with two layouts makes new views when the user opens or closes iPhone Duo, and the scroll
  position is then lost.
- **Make each of two columns a container with `accessibilityElement(children: .contain)`.** VoiceOver sorts by position, so without
  this it mixes the columns. Put it before a background that is higher than the column, such as `Landscape`. With the background in
  the container, VoiceOver reads the first column last on a normal iPhone. `XCUIDevice.shared.voiceOverService` gives the real order.
- **The safe area of iPhone Duo can be at the side.** The status bar is at the right of its outer screen, and at the right of its
  inner screen in landscape. The inner screen also rotates, although the app is portrait only. So get the middle of the screen
  from the width plus both insets, and let a background continue below the status bar.
- **Keep text in a column away from the fold.** It is at the middle of the inner screen, with a margin of 20 points on each
  side. `HorizonScreen.sideMargin` is larger, so give it to each text in a column. Text on the arc of the Sun does not have it.
- **Give text a fixed height next to a `Spacer` in a frame with a `minHeight`**, with `fixedSize(horizontal: false, vertical: true)`.
  A stack divides the height between its views, so text can become small or be cut off while there is free space.
- **Test each change of the main screen while iPhone Duo opens and closes**: in the middle of the scroll, with a sheet, with a
  search text and with a selected date. The simulator opens and closes with Device Hub, or with `XCUIDevice.shared.hinge` in a
  temporary UI test that is not in the repo.
