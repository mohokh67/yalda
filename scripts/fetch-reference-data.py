#!/usr/bin/env python3
"""Fetch the saved reference values for the Astronomy Engine tests.

Usage:
    scripts/fetch-reference-data.py

The Places and days come from test-cases.json in the Reference folder of the
tests. The script replaces the other files in that folder. The tests read only
the saved files, so run this script only when test-cases.json changes.
It needs internet and takes about 9 minutes, because it waits between requests.

Sources:
    USNO Astronomical Applications API, https://aa.usno.navy.mil/data/api
    sunrise-sunset.org API v2, https://sunrise-sunset.org/api
    NASA Five Millennium Catalog of Lunar Eclipses, https://eclipse.gsfc.nasa.gov/lunar.html
"""

import datetime
import html
import json
import pathlib
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import zoneinfo

REFERENCE = (
    pathlib.Path(__file__).resolve().parent.parent
    / "Packages/AstronomyEngine/Tests/AstronomyEngineTests/Reference"
)
USNO = "https://aa.usno.navy.mil/api"
SUNRISE_SUNSET = "https://api.sunrise-sunset.org/v2"
NASA_LUNAR = "https://eclipse.gsfc.nasa.gov/LEcat5/LE2001-2100.html"
SECONDS_BETWEEN_REQUESTS = 3
SECONDS_BEFORE_RETRY = 30


def fetch(url, **query):
    if query:
        url += "?" + urllib.parse.urlencode(query, safe=",")
    request = urllib.request.Request(url, headers={"User-Agent": "reference-data-fetch"})
    time.sleep(SECONDS_BETWEEN_REQUESTS)
    try:
        return read(request)
    except urllib.error.HTTPError:
        raise
    except OSError as error:
        # USNO sometimes closes the connection. Wait, and try one more time.
        print("retry after", error, file=sys.stderr)
        time.sleep(SECONDS_BEFORE_RETRY)
        return read(request)


def read(request):
    with urllib.request.urlopen(request, timeout=60) as response:
        return response.read().decode("utf-8")


def coords(place):
    return f"{place['latitude']},{place['longitude']}"


def utc_offset_hours(place, date):
    # The offset at noon. On a day when the clocks change, this is the new offset.
    noon = datetime.datetime.fromisoformat(date + "T12:00")
    offset = noon.replace(tzinfo=zoneinfo.ZoneInfo(place["timeZone"])).utcoffset()
    return offset.total_seconds() / 3600


def usno_days(cases):
    return [
        {
            "place": place["name"],
            "date": day["date"],
            "response": json.loads(
                fetch(
                    f"{USNO}/rstt/oneday",
                    date=day["date"],
                    coords=coords(place),
                    tz=utc_offset_hours(place, day["date"]),
                )
            ),
        }
        for place in cases["places"]
        for day in cases["days"]
    ]


def usno_days_of_each_place(cases, days):
    places = cases["places"] + cases["shortDaysAndNights"]["places"] + cases["lightPeriods"]["places"]
    return [
        day
        for place in places
        if place["name"] in days
        for day in usno_days({"places": [place], "days": days[place["name"]]})
    ]


def usno_moon_phases(cases):
    return json.loads(fetch(f"{USNO}/moon/phases/year", year=cases["moonPhaseYear"]))


def usno_solar_eclipse(place, date):
    try:
        body = fetch(f"{USNO}/eclipses/solar/date", date=date, coords=coords(place), height=0)
    except urllib.error.HTTPError as error:
        body = error.read().decode("utf-8")
        # For an eclipse that the Place cannot see, USNO answers 400 with this message.
        if "not visible from selected location" not in body:
            raise
    return json.loads(body)


def usno_solar_eclipses(cases):
    first, last = cases["solarEclipseYears"]
    dates = []
    for year in range(first, last + 1):
        eclipses = json.loads(fetch(f"{USNO}/eclipses/solar/year", year=year))
        dates += [
            f"{e['year']}-{e['month']:02}-{e['day']:02}" for e in eclipses["eclipses_in_year"]
        ]
    return [
        {
            "place": place["name"],
            "date": date,
            "response": usno_solar_eclipse(place, date),
        }
        for place in cases["places"]
        for date in dates
    ]


def sunrise_sunset_range(place, dates):
    # The API asks for one date range instead of one request for each day.
    response = json.loads(
        fetch(
            SUNRISE_SUNSET,
            lat=place["latitude"],
            lng=place["longitude"],
            tz=place["timeZone"],
            date_start=min(dates),
            date_end=max(dates),
        )
    )
    days = [day for day in response["days"] if day["date"] in dates]
    return {"place": place["name"], "tzid": response["tzid"], "days": days}


def sunrise_sunset_days(cases):
    dates = [day["date"] for day in cases["days"]]
    return [sunrise_sunset_range(place, dates) for place in cases["places"]]


def sunrise_sunset_daylight(cases):
    # Daylight Change needs each day and the day before it.
    days = [datetime.date.fromisoformat(day["date"]) for day in cases["days"]]
    dates = {str(day - datetime.timedelta(days=before)) for day in days for before in (0, 1)}
    return [
        {
            "place": place["name"],
            "seconds": {
                day["date"]: day["day_length"] for day in sunrise_sunset_range(place, dates)["days"]
            },
        }
        for place in cases["places"]
    ]


def sunrise_sunset_light(cases):
    # Each Place has its own days here.
    light = cases["lightPeriods"]
    return [
        sunrise_sunset_range(place, [day["date"] for day in light["days"][place["name"]]])
        for place in cases["places"] + light["places"]
        if place["name"] in light["days"]
    ]


def nasa_lunar_eclipses():
    page = html.unescape(re.sub(r"<[^>]*>", "", fetch(NASA_LUNAR)))
    rows = [line.rstrip() for line in page.splitlines() if re.match(r"\d{5}  \d{4} ", line)]
    return "\n".join(rows) + "\n"


def main():
    cases = json.loads((REFERENCE / "test-cases.json").read_text(encoding="utf-8"))

    def save(name, text):
        (REFERENCE / name).write_text(text, encoding="utf-8")
        print("saved", name)

    def save_json(name, value):
        save(name, json.dumps(value, indent=1, ensure_ascii=False) + "\n")

    save_json("usno-days.json", usno_days(cases))
    save_json("usno-short-days.json", usno_days(cases["shortDaysAndNights"]))
    save_json("usno-next-events.json", usno_days_of_each_place(cases, cases["nextEvents"]))
    save_json("usno-moon-days.json", usno_days_of_each_place(cases, cases["moonDays"]))
    save_json("usno-moon-phases.json", usno_moon_phases(cases))
    save_json("usno-solar-eclipses.json", usno_solar_eclipses(cases))
    save_json("sunrise-sunset-days.json", sunrise_sunset_days(cases))
    save_json("sunrise-sunset-light.json", sunrise_sunset_light(cases))
    save_json("sunrise-sunset-daylight.json", sunrise_sunset_daylight(cases))
    save("nasa-lunar-eclipses.txt", nasa_lunar_eclipses())


if __name__ == "__main__":
    main()
