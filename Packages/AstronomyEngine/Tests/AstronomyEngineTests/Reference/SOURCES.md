# Sources of the reference values

`scripts/fetch-reference-data.py` saved these files on 2026-12-29. It reads the
Places and days from `test-cases.json`. The tests read only these files.

| File | Source | Units and rounding |
| --- | --- | --- |
| `usno-days.json` | [USNO API](https://aa.usno.navy.mil/data/api), Complete Sun and Moon Data for One Day | Local time at the offset `tz`, rounded to the minute. Illumination is a full percent, at noon. |
| `usno-short-days.json` | The same as `usno-days.json`, saved on 2026-12-30. Only the Sky Report tests use it: the search of Astronomy Engine does not find these short days. | The same as `usno-days.json` |
| `usno-next-events.json` | The same as `usno-days.json`, saved on 2026-12-30. Only the Sky Report tests use it, for the Next Event. | The same as `usno-days.json` |
| `usno-moon-days.json` | The same as `usno-days.json`, saved on 2026-12-30. Only the Sky Report tests use it, for days with no Moonrise or no Moonset, with two of them, and with a very short time between them. | The same as `usno-days.json` |
| `usno-lunar-eclipse-days.json` | The same as `usno-days.json`, saved on 2026-12-30. Only the Sky Report tests use it, for Moonrise and Moonset during a Lunar Eclipse. | The same as `usno-days.json` |
| `usno-week-days.json` | The same as `usno-days.json`, saved on 2026-12-30. Only the Sky Report tests use it. With days from the other files, it has a week when the clocks change in London, and a week when the Polar Night ends in Tromsø. | The same as `usno-days.json` |
| `usno-first-and-last-years.json` | The same as `usno-days.json`, saved on 2026-12-30. Only the Sky Report tests use it, for the first and the last dates that the user can select. | The same as `usno-days.json`. The times in Paris are in UTC, because USNO accepts only offsets of full quarters of an hour. |
| `usno-moon-phases.json` | USNO API, Phases of the Moon | UTC, rounded to the minute |
| `usno-solar-eclipses.json` | USNO API, Solar Eclipse Calculator | UT1, to 0.1 second. The response has an `error` when the Place cannot see the eclipse. |
| `usno-more-solar-eclipses.json` | The same as `usno-solar-eclipses.json`, saved on 2026-12-30. Only the Sky Report tests use it, for total and annular eclipses and for eclipses at Sunrise or Sunset. | The same as `usno-solar-eclipses.json`. Sunrise and Sunset are rounded to the minute. |
| `usno-solstices.json` | USNO API, Earth's Seasons and Apsides, saved on 2026-12-30. Only the Sky Report tests use it. | UTC, rounded to the minute |
| `sunrise-sunset-days.json` | [sunrise-sunset.org API v2](https://sunrise-sunset.org/api) | Local time with offset, to the second |
| `sunrise-sunset-daylight.json` | The same API, saved on 2026-12-30. It has the Daylight of each test day and of the day before it. Only the Sky Report tests use it, for Daylight Change. | Seconds, rounded to the full second |
| `sunrise-sunset-light.json` | The same as `sunrise-sunset-days.json`, saved on 2026-12-30. Only the Sky Report tests use it, for days when Golden Hour, Blue Hour or Twilight goes on across noon or midnight. | The same as `sunrise-sunset-days.json` |
| `nasa-lunar-eclipses.txt` | [NASA Five Millennium Catalog of Lunar Eclipses](https://eclipse.gsfc.nasa.gov/LEcat5/LE2001-2100.html) | Greatest eclipse in Terrestrial Time, to the second. Subtract the delta T column to get UT. Durations are to 0.1 minute. |
| `nasa-solar-eclipses.txt` | [NASA Five Millennium Catalog of Solar Eclipses](https://eclipse.gsfc.nasa.gov/SEcat5/SE2001-2100.html), saved on 2026-12-30. Only the Sky Report tests use it. | Greatest eclipse in Terrestrial Time, to the second, as for the Lunar Eclipses. |
| `nasa-local-solar-eclipses.json` | [NASA Besselian Elements](https://eclipse.gsfc.nasa.gov/SEcat5/beselm.html), saved on 2026-12-30. The script calculates the times and the coverage at each Place from them. Only the Sky Report tests use it, because USNO gives no local data after 2026, and no coverage at Sunrise or Sunset. | UT, to the second. Coverage is a percentage of the area of the Sun, to 0.1. |

USNO documents local Solar Eclipse data only for 2017 to 2024. It also answers
for 2025, 2026 and some earlier years, and the tests use those answers.

## Credits

- Twilight, Golden Hour, Blue Hour and Daylight Change: Sun data by [Sunrise-Sunset.org](https://sunrise-sunset.org).
- Lunar and Solar Eclipses from NASA: "Eclipse Predictions by Fred Espenak and Jean Meeus (NASA's GSFC)".
- All other values: U.S. Naval Observatory, Astronomical Applications Department.
