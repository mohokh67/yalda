# Sources of the reference values

`scripts/fetch-reference-data.py` saved these files on 2026-12-29. It reads the
Places and days from `test-cases.json`. The tests read only these files.

| File | Source | Units and rounding |
| --- | --- | --- |
| `usno-days.json` | [USNO API](https://aa.usno.navy.mil/data/api), Complete Sun and Moon Data for One Day | Local time at the offset `tz`, rounded to the minute. Illumination is a full percent, at noon. |
| `usno-short-days.json` | The same as `usno-days.json`, saved on 2026-12-30. Only the Sky Report tests use it: the search of Astronomy Engine does not find these short days. | The same as `usno-days.json` |
| `usno-next-events.json` | The same as `usno-days.json`, saved on 2026-12-30. Only the Sky Report tests use it, for the Next Event. | The same as `usno-days.json` |
| `usno-moon-days.json` | The same as `usno-days.json`, saved on 2026-12-30. Only the Sky Report tests use it, for days with no Moonrise or no Moonset, with two of them, and with a very short time between them. | The same as `usno-days.json` |
| `usno-moon-phases.json` | USNO API, Phases of the Moon | UTC, rounded to the minute |
| `usno-solar-eclipses.json` | USNO API, Solar Eclipse Calculator | UT1, to 0.1 second. The response has an `error` when the Place cannot see the eclipse. |
| `sunrise-sunset-days.json` | [sunrise-sunset.org API v2](https://sunrise-sunset.org/api) | Local time with offset, to the second |
| `sunrise-sunset-daylight.json` | The same API, saved on 2026-12-30. It has the Daylight of each test day and of the day before it. Only the Sky Report tests use it, for Daylight Change. | Seconds, rounded to the full second |
| `sunrise-sunset-light.json` | The same as `sunrise-sunset-days.json`, saved on 2026-12-30. Only the Sky Report tests use it, for days when Golden Hour, Blue Hour or Twilight goes on across noon or midnight. | The same as `sunrise-sunset-days.json` |
| `nasa-lunar-eclipses.txt` | [NASA Five Millennium Catalog of Lunar Eclipses](https://eclipse.gsfc.nasa.gov/LEcat5/LE2001-2100.html) | Greatest eclipse in Terrestrial Time, to the second. Subtract the delta T column to get UT. Durations are to 0.1 minute. |

USNO documents local Solar Eclipse data only for 2017 to 2024. It also answers
for 2025 and 2026, and the tests use those answers.

## Credits

- Twilight, Golden Hour, Blue Hour and Daylight Change: Sun data by [Sunrise-Sunset.org](https://sunrise-sunset.org).
- Lunar Eclipses: "Eclipse Predictions by Fred Espenak and Jean Meeus (NASA's GSFC)".
- All other values: U.S. Naval Observatory, Astronomical Applications Department.
