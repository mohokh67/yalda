# Calculate Sun and Moon data on the device

Yalda calculates all Sun and Moon data on the phone with [Astronomy Engine](https://github.com/cosinekitty/astronomy) (MIT license, C source). It does not get this data from an API. Widgets then work without a network, the user's coordinates do not go to a sun-data service, and no free service can stop the app. The app needs internet only to search for a Place.

## Considered options

- **[sunrise-sunset.org v2](https://sunrise-sunset.org/api)**: free, no key, up to 366 days in one request. It gives all daily Sun and Moon data. It needs a visible credit link, it gives no exact Full Moon time, and its documentation shows no eclipse data.
- **[USNO API](https://aa.usno.navy.mil/data/api)**: free and official. It gives exact Moon Phase times. Its one-day data has only Civil Twilight.
- **[sunrisesunset.io](https://sunrisesunset.io/api/)**: free, with similar data to sunrise-sunset.org. It needs a credit link in every location that shows the data.
- **[MET Norway Sunrise 3.0](https://api.met.no/)**: free. It gives no Twilight.

## Backup plan

The first build task compares Astronomy Engine with USNO data. If the times differ by more than 2 minutes in normal test cities, Yalda uses sunrise-sunset.org v2 with a one-year cache for each Place, and USNO for Full Moon times. This is one decision during the build. The app does not change its source while it runs.

The rest of the app gets its data through one interface, so a change of source does not change the screens or the widgets.

## Consequences

- Astronomy Engine has no `Package.swift` at its root, so the project must contain its C source in a local Swift package.
- With the backup plan, version 1 has no eclipse data, because eclipses need a different source.
