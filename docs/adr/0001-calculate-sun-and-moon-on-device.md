# Calculate Sun and Moon data on the device

Yalda calculates all Sun and Moon data on the phone with [Astronomy Engine](https://github.com/cosinekitty/astronomy) (MIT license, C source). It does not get this data from an API. Widgets then work without a network, the user's coordinates do not go to a sun-data service, and no free service can stop the app. The app needs internet only to search for a Place and to get the name of Current Location.

## Considered options

- **[sunrise-sunset.org v2](https://sunrise-sunset.org/api)**: free, no key, up to 366 days in one request. It gives all daily Sun and Moon data. It needs a visible credit link, it gives no exact Full Moon time, and its documentation shows no eclipse data.
- **[USNO API](https://aa.usno.navy.mil/data/api)**: free and official. It gives exact Moon Phase times. Its one-day data has only Civil Twilight.
- **[sunrisesunset.io](https://sunrisesunset.io/api/)**: free, with similar data to sunrise-sunset.org. It needs a credit link in every location that shows the data.
- **[MET Norway Sunrise 3.0](https://api.met.no/)**: free. It gives no Twilight.

## Backup plan

The first build task compares Astronomy Engine with USNO data. If the times differ by more than 2 minutes in normal test cities, Yalda uses sunrise-sunset.org v2 with a one-year cache for each Place, and USNO for Full Moon times. This is one decision during the build. The app does not change its source while it runs.

The rest of the app gets its data through one interface, so a change of source does not change the screens or the widgets.

## Result of the accuracy check

Decision on 2026-12-30: the **main plan**. Astronomy Engine 2.1.19 was compared with saved values from USNO, sunrise-sunset.org v2 and NASA (issue #2). The limit is 2 minutes.

| Event | Largest difference |
| --- | --- |
| Sunrise, Sunset, Civil Twilight, Moonrise and Moonset (London, Tokyo, Sydney) | 31 s |
| Nautical and Astronomical Twilight, Golden Hour and Blue Hour (London, Tokyo, Sydney) | 5 s |
| Solar Eclipse (London, Tokyo, Sydney) | 15 s |
| Moon Phase (worldwide) | 80 s |
| Lunar Eclipse (worldwide) | 25 s |

USNO rounds most times to the minute, which explains up to 30 s. The unmodified library was up to 244 s different for the start and end of 6 of the 228 Lunar Eclipses from 2001 to 2100, because its shadow of the Earth is larger than NASA's. The project owner decided to change that one constant in our copy of the library to NASA's size. The backup plan does not solve this problem, because it has no eclipse data.

## Consequences

- Astronomy Engine has no `Package.swift` at its root, so the project must contain its C source in a local Swift package.
- Our copy of the library has one changed constant. Apply the change again at each update of the library. `ORIGIN.md` in the package describes it.
- The Moon Phase times of the library are about 40 s late, because it does not include the aberration of the Sun. The Sky Report corrects them. The largest difference from USNO is then 35 s.
- The app accepts dates from 1900 to 2100. In 1900 and in 2100, Sunrise, Sunset, Twilight, Moonrise and Moonset stay within one minute of USNO. In 2100, a Full Moon and a Solstice are about 90 s earlier than in USNO, but still inside the limit. The reason is delta T, the difference that comes from the slow change in the rotation of the Earth. The two sources expect a different value for that year, and nobody knows the real one.
- With the backup plan, version 1 has no eclipse data, because eclipses need a different source.
