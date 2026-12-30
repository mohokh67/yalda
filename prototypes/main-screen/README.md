# Prototype: main screen and Today widget

**This is throwaway code for issue #3. Do not merge it.** It answers one question: what must the main screen and the Today widget look like?

There are three designs. All three show the same Place, date and values, so you compare the design and not the content. The project owner selects one and writes the reasons in a comment on issue #3. The selection can also take a part from a different design, for example "A, with the week of C".

| Design | Idea in one line |
|---|---|
| A "Horizon" | A picture. The sky has its real color for this minute, and the Sun arc goes through the horizon. |
| B "Almanac" | A printed page. Morning is on the left, evening is on the right, and there is no picture of the day. |
| C "Layers" | A poster. Each kind of light is one flat color field, and a scroll goes down from day into night. |

## How to run it

You need Xcode with an iOS 26 or later simulator that has the iPhone 18 Pro. From the root of the repository, on the branch `prototype/main-screen-designs`:

```sh
./prototypes/main-screen/run.sh
```

The script makes its own simulator with the name `yalda-prototype`. It does not change your other simulators. As an alternative, open `YaldaPrototype.xcodeproj` in Xcode and press Run.

The black bar at the bottom is not a part of the designs. Its arrows change the design. The other controls change the case, change between the main screen and the widgets, and change between light and dark mode.

You can also start at one combination:

```sh
./prototypes/main-screen/run.sh -design B -case evening -mode dark -screen widgets
```

| Argument | Values |
|---|---|
| `-design` | `A`, `B`, `C` |
| `-case` | `day`, `evening`, `polar`, `noplace` |
| `-mode` | `light`, `dark` |
| `-screen` | `main`, `widgets` |
| `-page` | `0`, `1`, `2` (start lower on the page) |
| `-bar` | `on`, `off` |

`screenshots.sh` takes all the screenshots again, and `overview.sh` makes the three overview images. To remove the simulator, use `xcrun simctl delete yalda-prototype`.

## Overview

Each image shows five main screens, with the widgets below them.

### A "Horizon"

![Overview of design A](overview-A.png)

### B "Almanac"

![Overview of design B](overview-B.png)

### C "Layers"

![Overview of design C](overview-C.png)

## Side by side

### Normal day

London, Thursday 18 March 2027, 14:20. The Next Event is Sunset at 18:10.

| | A "Horizon" | B "Almanac" | C "Layers" |
|---|---|---|---|
| Light, top | <img src="screenshots/A-day-light-main-1.jpg" width="240" alt="Design A, light, top"> | <img src="screenshots/B-day-light-main-1.jpg" width="240" alt="Design B, light, top"> | <img src="screenshots/C-day-light-main-1.jpg" width="240" alt="Design C, light, top"> |
| Light, lower part | <img src="screenshots/A-day-light-main-2.jpg" width="240" alt="Design A, light, lower part"> | <img src="screenshots/B-day-light-main-2.jpg" width="240" alt="Design B, light, lower part"> | <img src="screenshots/C-day-light-main-2.jpg" width="240" alt="Design C, light, lower part"> |
| Light, end | <img src="screenshots/A-day-light-main-3.jpg" width="240" alt="Design A, light, end"> | (the page ends above) | <img src="screenshots/C-day-light-main-3.jpg" width="240" alt="Design C, light, end"> |
| Light, widgets | <img src="screenshots/A-day-light-widgets.jpg" width="240" alt="Design A, light, widgets"> | <img src="screenshots/B-day-light-widgets.jpg" width="240" alt="Design B, light, widgets"> | <img src="screenshots/C-day-light-widgets.jpg" width="240" alt="Design C, light, widgets"> |
| Dark, top | <img src="screenshots/A-day-dark-main-1.jpg" width="240" alt="Design A, dark, top"> | <img src="screenshots/B-day-dark-main-1.jpg" width="240" alt="Design B, dark, top"> | <img src="screenshots/C-day-dark-main-1.jpg" width="240" alt="Design C, dark, top"> |
| Dark, lower part | <img src="screenshots/A-day-dark-main-2.jpg" width="240" alt="Design A, dark, lower part"> | <img src="screenshots/B-day-dark-main-2.jpg" width="240" alt="Design B, dark, lower part"> | <img src="screenshots/C-day-dark-main-2.jpg" width="240" alt="Design C, dark, lower part"> |
| Dark, end | <img src="screenshots/A-day-dark-main-3.jpg" width="240" alt="Design A, dark, end"> | (the page ends above) | <img src="screenshots/C-day-dark-main-3.jpg" width="240" alt="Design C, dark, end"> |
| Dark, widgets | <img src="screenshots/A-day-dark-widgets.jpg" width="240" alt="Design A, dark, widgets"> | <img src="screenshots/B-day-dark-widgets.jpg" width="240" alt="Design B, dark, widgets"> | <img src="screenshots/C-day-dark-widgets.jpg" width="240" alt="Design C, dark, widgets"> |

### Evening after Sunset

The same day in London at 18:36, in the Blue Hour. The Next Event is Sunrise tomorrow at 06:06.

| | A "Horizon" | B "Almanac" | C "Layers" |
|---|---|---|---|
| Light, top | <img src="screenshots/A-evening-light-main-1.jpg" width="240" alt="Design A, light, top"> | <img src="screenshots/B-evening-light-main-1.jpg" width="240" alt="Design B, light, top"> | <img src="screenshots/C-evening-light-main-1.jpg" width="240" alt="Design C, light, top"> |
| Light, lower part | <img src="screenshots/A-evening-light-main-2.jpg" width="240" alt="Design A, light, lower part"> | <img src="screenshots/B-evening-light-main-2.jpg" width="240" alt="Design B, light, lower part"> | <img src="screenshots/C-evening-light-main-2.jpg" width="240" alt="Design C, light, lower part"> |
| Light, end | <img src="screenshots/A-evening-light-main-3.jpg" width="240" alt="Design A, light, end"> | (the page ends above) | <img src="screenshots/C-evening-light-main-3.jpg" width="240" alt="Design C, light, end"> |
| Light, widgets | <img src="screenshots/A-evening-light-widgets.jpg" width="240" alt="Design A, light, widgets"> | <img src="screenshots/B-evening-light-widgets.jpg" width="240" alt="Design B, light, widgets"> | <img src="screenshots/C-evening-light-widgets.jpg" width="240" alt="Design C, light, widgets"> |
| Dark, top | <img src="screenshots/A-evening-dark-main-1.jpg" width="240" alt="Design A, dark, top"> | <img src="screenshots/B-evening-dark-main-1.jpg" width="240" alt="Design B, dark, top"> | <img src="screenshots/C-evening-dark-main-1.jpg" width="240" alt="Design C, dark, top"> |
| Dark, lower part | <img src="screenshots/A-evening-dark-main-2.jpg" width="240" alt="Design A, dark, lower part"> | <img src="screenshots/B-evening-dark-main-2.jpg" width="240" alt="Design B, dark, lower part"> | <img src="screenshots/C-evening-dark-main-2.jpg" width="240" alt="Design C, dark, lower part"> |
| Dark, end | <img src="screenshots/A-evening-dark-main-3.jpg" width="240" alt="Design A, dark, end"> | (the page ends above) | <img src="screenshots/C-evening-dark-main-3.jpg" width="240" alt="Design C, dark, end"> |
| Dark, widgets | <img src="screenshots/A-evening-dark-widgets.jpg" width="240" alt="Design A, dark, widgets"> | <img src="screenshots/B-evening-dark-widgets.jpg" width="240" alt="Design B, dark, widgets"> | <img src="screenshots/C-evening-dark-widgets.jpg" width="240" alt="Design C, dark, widgets"> |

### Polar Night

Tromsø, Thursday 17 December 2026, 11:10. Golden Hour is one unbroken period, and this day has no Moonset. The iPhone is in London, so its status bar shows 10:10 and the app shows a time zone label.

| | A "Horizon" | B "Almanac" | C "Layers" |
|---|---|---|---|
| Light, top | <img src="screenshots/A-polar-light-main-1.jpg" width="240" alt="Design A, light, top"> | <img src="screenshots/B-polar-light-main-1.jpg" width="240" alt="Design B, light, top"> | <img src="screenshots/C-polar-light-main-1.jpg" width="240" alt="Design C, light, top"> |
| Light, lower part | <img src="screenshots/A-polar-light-main-2.jpg" width="240" alt="Design A, light, lower part"> | <img src="screenshots/B-polar-light-main-2.jpg" width="240" alt="Design B, light, lower part"> | <img src="screenshots/C-polar-light-main-2.jpg" width="240" alt="Design C, light, lower part"> |
| Light, end | <img src="screenshots/A-polar-light-main-3.jpg" width="240" alt="Design A, light, end"> | (the page ends above) | <img src="screenshots/C-polar-light-main-3.jpg" width="240" alt="Design C, light, end"> |
| Light, widgets | <img src="screenshots/A-polar-light-widgets.jpg" width="240" alt="Design A, light, widgets"> | <img src="screenshots/B-polar-light-widgets.jpg" width="240" alt="Design B, light, widgets"> | <img src="screenshots/C-polar-light-widgets.jpg" width="240" alt="Design C, light, widgets"> |
| Dark, top | <img src="screenshots/A-polar-dark-main-1.jpg" width="240" alt="Design A, dark, top"> | <img src="screenshots/B-polar-dark-main-1.jpg" width="240" alt="Design B, dark, top"> | <img src="screenshots/C-polar-dark-main-1.jpg" width="240" alt="Design C, dark, top"> |
| Dark, lower part | <img src="screenshots/A-polar-dark-main-2.jpg" width="240" alt="Design A, dark, lower part"> | <img src="screenshots/B-polar-dark-main-2.jpg" width="240" alt="Design B, dark, lower part"> | <img src="screenshots/C-polar-dark-main-2.jpg" width="240" alt="Design C, dark, lower part"> |
| Dark, end | <img src="screenshots/A-polar-dark-main-3.jpg" width="240" alt="Design A, dark, end"> | (the page ends above) | <img src="screenshots/C-polar-dark-main-3.jpg" width="240" alt="Design C, dark, end"> |
| Dark, widgets | <img src="screenshots/A-polar-dark-widgets.jpg" width="240" alt="Design A, dark, widgets"> | <img src="screenshots/B-polar-dark-widgets.jpg" width="240" alt="Design B, dark, widgets"> | <img src="screenshots/C-polar-dark-widgets.jpg" width="240" alt="Design C, dark, widgets"> |

### No Place

Thursday 18 March 2027, 21:30. The app does not know a Place, so there are no Sunrise, Sunset, Moonrise or Moonset times. Eclipse times are for the whole world.

| | A "Horizon" | B "Almanac" | C "Layers" |
|---|---|---|---|
| Light, top | <img src="screenshots/A-noplace-light-main-1.jpg" width="240" alt="Design A, light, top"> | <img src="screenshots/B-noplace-light-main-1.jpg" width="240" alt="Design B, light, top"> | <img src="screenshots/C-noplace-light-main-1.jpg" width="240" alt="Design C, light, top"> |
| Light, lower part | <img src="screenshots/A-noplace-light-main-2.jpg" width="240" alt="Design A, light, lower part"> | <img src="screenshots/B-noplace-light-main-2.jpg" width="240" alt="Design B, light, lower part"> | <img src="screenshots/C-noplace-light-main-2.jpg" width="240" alt="Design C, light, lower part"> |
| Light, widgets | <img src="screenshots/A-noplace-light-widgets.jpg" width="240" alt="Design A, light, widgets"> | <img src="screenshots/B-noplace-light-widgets.jpg" width="240" alt="Design B, light, widgets"> | <img src="screenshots/C-noplace-light-widgets.jpg" width="240" alt="Design C, light, widgets"> |
| Dark, top | <img src="screenshots/A-noplace-dark-main-1.jpg" width="240" alt="Design A, dark, top"> | <img src="screenshots/B-noplace-dark-main-1.jpg" width="240" alt="Design B, dark, top"> | <img src="screenshots/C-noplace-dark-main-1.jpg" width="240" alt="Design C, dark, top"> |
| Dark, lower part | <img src="screenshots/A-noplace-dark-main-2.jpg" width="240" alt="Design A, dark, lower part"> | <img src="screenshots/B-noplace-dark-main-2.jpg" width="240" alt="Design B, dark, lower part"> | <img src="screenshots/C-noplace-dark-main-2.jpg" width="240" alt="Design C, dark, lower part"> |
| Dark, widgets | <img src="screenshots/A-noplace-dark-widgets.jpg" width="240" alt="Design A, dark, widgets"> | <img src="screenshots/B-noplace-dark-widgets.jpg" width="240" alt="Design B, dark, widgets"> | <img src="screenshots/C-noplace-dark-widgets.jpg" width="240" alt="Design C, dark, widgets"> |

## Design notes

### A "Horizon"

**Idea.** The page is a landscape. The sky is above, the ground is below, and the horizon is the line between them. The Sun arc is above the horizon in Daylight and below it at night. Below the horizon, the depth shows how dark it is: Civil, Nautical and Astronomical Twilight, then night. The arc has a different color for each part. The mode changes how bright the picture is, not the hour in it.

**Strong points**

- You see the state of the day before you read a number.
- It explains a Polar Night without words: the arc comes near the horizon and does not touch it.
- Sunrise, Sunset and Daylight are on the arc, at the point where they occur.
- It gives strong screenshots for the App Store.

**Weak points**

- It is the most work. The sky needs a color for each height of the Sun, and text must be readable on all of them. This prototype was checked at four Sun heights only.
- The widgets need more updates than the spec plans. The spec makes a new entry at the Next Event and at midnight. The sky color must change more frequently, or it is wrong.
- The top of the page is large, so Twilight, Moon and week are lower on the page than in B.
- The arc is not to scale. Deep night is made flat to give Twilight more room.

**Largest text size.** Tested on the first screen: it breaks. The labels on the arc run into each other. The arc must become a picture without text, with the times in a list below it.

**Two columns on iPhone Duo.** Not tested. The sky and the arc can stay in the left column while the right column scrolls. The horizon can go through both columns.

### B "Almanac"

**Idea.** The day is symmetrical, so the page is too. Each row has the morning time, the name and the evening time. The rows go away from noon: Sunrise and Sunset, Golden Hour, Blue Hour, then the three stages of Twilight. Times that are over are gray. One color, pomegranate, shows only what is important now.

**Strong points**

- It shows the most data at once. All of the Sun and Moon data for Today is on the first screen.
- The headline is a sentence, so the Next Event is clear. VoiceOver can read it as one sentence (expected, not tested).
- It is the least work. The Moon is the only drawing.
- The widgets need almost no color, so they can stay clear on a tinted Home Screen (expected, not tested).

**Weak points**

- You must read it. It does not show Daylight or the present moment as a picture.
- It is quiet. Next to other apps in the App Store, it can look plain.
- The rows of Twilight show a start on the left and an end on the right, but no word says so.
- The small labels in the widgets are thin and italic, and are the least readable text in the three designs.

**Largest text size.** Tested on the first screen: it breaks. A mirror row is wider than the screen. Each row must become three lines: the name, the morning time and the evening time.

**Two columns on iPhone Duo.** Not tested. This is the most natural fit: two pages of an open book, with the Sun on the left page and the Moon, week and dates on the right page.

### C "Layers"

**Idea.** The order of the spec is also the order of the light: Daylight, Golden Hour, Blue Hour, Twilight, then night with the Moon. Each has one flat color field. Each field shows what comes next in large type and the rest in small type. The first field is yellow when the Sun is up and dark blue when it is down. On a Polar Night, the yellow field is gone. In dark mode the fields become dark and the type gets the color.

**Strong points**

- You can read the Next Event from the other side of a room, on the main screen and in the widgets.
- The color of the widget tells you if the Sun is up. This changes only at Sunrise and Sunset, so it agrees with the widget updates in the spec.
- The week shows seven days as columns of light, and the same colors have the same meaning in it.
- Golden Hour and Blue Hour are easy to find, because they have their own color.

**Weak points**

- It is loud. Some users can find it too much for an app that they open each day.
- It depends on color. A tinted Home Screen removes the fields, so the widgets need a second version (expected, not tested).
- The very large digits use much of the first screen, and the text in the week columns is small.
- With 12-hour time, "6:10 PM" is longer, so the large digits must become smaller.

**Largest text size.** Tested on the first screen: it bends but does not break. All text stays on the screen, but words break in the middle. The row with Sunrise, Daylight and change must become a list.

**Two columns on iPhone Duo.** Not tested. The light fields can go on the left, and the Moon, the week and the four squares on the right. The two columns must end at the same height, or the color fields leave a hole.

## Known gaps against the spec

A review against the spec found these points. They do not change the choice between the designs, so they are not repaired here. The real screens must repair them.

- **All designs:** the Polar Night widgets have no time zone label. Only the main screens have it.
- **A and C:** the Twilight rows give one start and one end, so Twilight reads as one period that includes Daylight. It is two periods, one in the morning and one in the evening.
- **B and C:** after Sunset, the widgets show the Sunrise of tomorrow in the place of the Sunrise of Today. A shows both.
- **B:** there are arrows for the day before and the day after, but no visible date picker.
- **B:** in light mode, the small Moons of the week are almost empty circles, so a Full Moon can look like a New Moon.
- **C:** in the Polar Night week, the times are Civil Twilight, but they are on the color of Nautical Twilight.
- **A and B:** the largest text size breaks the layout, as the design notes say.

## What is real and what is not

- The values are fixed. Almost all are in `Sources/SampleData.swift`, and three short texts are in the designs. They were calculated once with Astronomy Engine for the real Place and date, so they are believable. They are not checked against USNO.
- Buttons, Places and dates in the designs do nothing. Only the black bar works.
- The widgets are SwiftUI views at 158 x 158 and 338 x 158 points, the sizes on a 393-point iPhone. There is no widget extension.
- Times are in 24-hour format only.
- VoiceOver was not tested.
