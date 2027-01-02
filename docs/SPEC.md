# Yalda version 1

Yalda is a free iPhone app that shows Sun and Moon events for a Place. It has widgets. It does not show weather. The terms in this file are defined in [GLOSSARY.md](../GLOSSARY.md).

## Scope

- App Store, free, English only. Text is ready for translation.
- iOS 26 and later, iPhone only.
- Name: "Yalda". If the name is not available, use "Yalda: Sun & Moon".
- No account, ads, analytics or tracking. Saved Places stay on the phone.

Features for later versions are in [BACKLOG.md](BACKLOG.md).

## Data

The app calculates all Sun and Moon data on the phone. See [ADR 0001](adr/0001-calculate-sun-and-moon-on-device.md) for the reasons and the backup plan.

- Sunrise, Sunset, Daylight and Daylight Change
- Golden Hour and Blue Hour
- Civil, Nautical and Astronomical Twilight
- Moonrise, Moonset, Moon Phase and Illumination
- The next Full Moon, with date and time
- The next Solstice
- The next Yalda Night, with its date
- The next Solar Eclipse and the next Lunar Eclipse

## Places

- The user finds a Place by city, postcode or address with Apple MapKit. Only this search and the name of Current Location need internet.
- The user can save more than one Place.
- GPS permission is optional. If the user gives it, Current Location is also available.
- With no Place, the app shows only the Moon Phase, Illumination, Full Moon, Solstice, Yalda Night and worldwide eclipses, and an "Add a place" button.

## Screens

- **Main**: one Place at a time. Swipe to change the Place. A date picker shows any other date. From top to bottom: the Sun today, Golden Hour and Blue Hour, Twilight, Moon, the next 7 days (or 30, with a button), then the next Full Moon, Solstice, Yalda Night and eclipses.
- **Places**: search, add, change the order, delete.
- **About**: credits and privacy. A button at the end of the main screen opens it.

The main screen has one column on normal iPhone screens and two columns on the inner screen of iPhone Duo. In two columns, the Sun today stays on the screen, and the other data scrolls next to it. With the accessibility text sizes, the inner screen has one column too, because this text needs the full width.

## Widgets

| Widget | Size | Content |
|---|---|---|
| Today | Small | Sunrise, Sunset, Daylight |
| Today | Medium | The same, plus Golden Hour and Moon Phase |
| Week | Large | 7 days, each with Sunrise, Sunset, Daylight and Moon Phase |
| Moon | Small | Moon Phase, Illumination, next Full Moon. It works with no Place |
| Next Event | Lock Screen, wide | The Next Event with its time |
| Moon Phase | Lock Screen, round and wide | Moon Phase, Illumination. It works with no Place |

A new widget uses the first saved Place. The user can change the Place for each widget.

## Rules

- Times are in the time zone of the Place. A small label shows when that time zone is different from the time zone of the phone.
- The Today data changes at midnight at the Place. The Next Event is highlighted.
- On a Polar Night, the app shows "Sun stays down all day" and the date of the next Sunrise. On a Midnight Sun day, it shows "Sun stays up all day" and the date of the next Sunset. Twilight shows if it occurs.
- Only a Visible Eclipse shows for a Place. With no Place, the next eclipses worldwide show.
- The Moon picture is upside down for Places south of the equator.
- The time format and the light or dark mode follow the phone. Times show to the minute.
- VoiceOver and large text work on all screens and widgets. Only on the Lock Screen, iOS does not change the size of the text.

## Technology

- SwiftUI and WidgetKit. Astronomy Engine is the only outside code.
- Automatic tests compare the calculated times with saved USNO values for several cities. The cities include Tromsø and one city south of the equator.

## Build order

1. Create the private GitHub repository. All work goes to `main` through pull requests.
2. Compare Astronomy Engine with USNO data. Then decide between the main plan and the backup plan.
3. Make three throwaway designs of the main screen and the Today widget. The user selects one.
4. Build the calculation code with its tests.
5. Build the app screens.
6. Build the widgets.
7. Prepare the release: icon, screenshots, privacy policy and App Store text. The user creates the app record and submits the app.
