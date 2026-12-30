#!/usr/bin/env python3
"""Fetch the saved reference values for the Astronomy Engine tests.

Usage:
    scripts/fetch-reference-data.py

The Places and days come from test-cases.json in the Reference folder of the
tests. The script replaces the other files in that folder. The tests read only
the saved files, so run this script only when test-cases.json changes.
It needs internet and takes about 10 minutes, because it waits between requests.

Sources:
    USNO Astronomical Applications API, https://aa.usno.navy.mil/data/api
    sunrise-sunset.org API v2, https://sunrise-sunset.org/api
    NASA Five Millennium Catalogs of Lunar and Solar Eclipses, https://eclipse.gsfc.nasa.gov
    NASA Besselian Elements of Solar Eclipses. The script calculates local values from them.
"""

import datetime
import html
import json
import math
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
NASA_SOLAR = "https://eclipse.gsfc.nasa.gov/SEcat5/SE2001-2100.html"
NASA_ELEMENTS = "https://eclipse.gsfc.nasa.gov/SEbeselm/SEbeselm2001/SE{date:%Y%b%d}{type}beselm.html"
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
        return response.read().decode(response.headers.get_content_charset("utf-8"), errors="replace")


def coords(place):
    return f"{place['latitude']},{place['longitude']}"


def utc_offset_hours(place, date):
    # The offset at noon. On a day when the clocks change, this is the new offset.
    noon = datetime.datetime.fromisoformat(date + "T12:00")
    offset = noon.replace(tzinfo=zoneinfo.ZoneInfo(place["timeZone"])).utcoffset()
    hours = offset.total_seconds() / 3600
    # USNO accepts only full quarters of an hour. For old clocks with a different offset, use UTC.
    return hours if (hours * 4).is_integer() else 0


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
    return [
        day
        for name in days
        for day in usno_days({"places": [place_named(cases, name)], "days": days[name]})
    ]


def place_named(cases, name):
    groups = [cases] + [cases[group] for group in ("shortDaysAndNights", "lightPeriods", "solarEclipses", "firstAndLastYears")]
    return next(place for group in groups for place in group["places"] if place["name"] == name)


def usno_solstices(cases):
    return [
        event
        for year in cases["solsticeYears"]
        for event in json.loads(fetch(f"{USNO}/seasons", year=year))["data"]
        if event["phenom"] == "Solstice"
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


def usno_more_solar_eclipses(cases):
    return [
        {
            "place": name,
            "date": day["date"],
            "response": usno_solar_eclipse(place_named(cases, name), day["date"]),
        }
        for name, days in cases["solarEclipses"]["usnoDays"].items()
        for day in days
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


def nasa_catalog(url):
    rows = [line.rstrip() for line in fetch_text(url).splitlines() if re.match(r"\d{5}  \d{4} ", line)]
    return "\n".join(rows) + "\n"


def fetch_text(url):
    return html.unescape(re.sub(r"<[^>]*>", "", fetch(url)))


class SolarEclipseElements:
    """The shadow of the Moon as NASA publishes it.

    The formulas are from the "Explanatory Supplement to the Astronomical
    Almanac". All lengths are in radii of the Earth, and `t` is in hours
    after `t0`.
    """

    FLATTENING = 1 / 298.257
    # NASA gives the elements for 3 hours before and after t0. A long eclipse needs some minutes more.
    HOURS = 3.2

    def __init__(self, date, text):
        t0 = int(re.search(r"(\d\d):00:00\.0 TDT\s+\(=t0\)", text)[1])
        self.delta_t = float(re.search(r"T =\s+([\d.]+) s", text)[1])
        self.start = date + datetime.timedelta(hours=t0, seconds=-self.delta_t)
        rows = re.findall(r"^\s+[0-3]((?:\s+-?\d+\.\d+){2,6})\s*$", text, re.MULTILINE)
        self.rows = [[float(value) for value in row.split()] for row in rows]
        self.cone = [float(re.search(rf"Tan .{i} = ([\d.]+)", text)[1]) for i in (1, 2)]

    def value(self, column, t):
        return sum(row[column] * t**n for n, row in enumerate(self.rows) if column < len(row))

    def at(self, t, place):
        """How far the Place is from the axis of the shadow, and the radii of its two parts there."""
        x, y, declination, outer, inner, hour_angle = (self.value(column, t) for column in range(6))
        d = math.radians(declination)
        if place is None:
            # The first and the last point on Earth are where the shadow touches the edge of the Earth.
            squeeze = math.sqrt(1 - (2 - self.FLATTENING) * self.FLATTENING * math.cos(d) ** 2)
            return math.hypot(x, y / squeeze), 1 + outer, None
        h = math.radians(hour_angle + place["longitude"] - 0.00417807 * self.delta_t)
        latitude = math.atan((1 - self.FLATTENING) * math.tan(math.radians(place["latitude"])))
        sine, cosine = (1 - self.FLATTENING) * math.sin(latitude), math.cos(latitude)
        distance = math.hypot(
            x - cosine * math.sin(h), y - (sine * math.cos(d) - cosine * math.cos(h) * math.sin(d))
        )
        height = sine * math.sin(d) + cosine * math.cos(h) * math.cos(d)
        return distance, outer - height * self.cone[0], inner - height * self.cone[1]

    def coverage(self, t, place):
        """The percentage of the Sun that is covered."""
        distance, outer, inner = self.at(t, place)
        # The radius of the Moon and the distance, when the radius of the Sun is 1.
        moon, distance = (outer - inner) / (outer + inner), 2 * distance / (outer + inner)
        if distance >= 1 + moon:
            return 0.0
        if distance <= abs(1 - moon):
            return min(1, moon**2) * 100
        # Add the area of the Sun that is behind the Moon in narrow vertical strips.
        strips = 100_000
        area = 0
        for i in range(strips):
            x = -1 + (i + 0.5) * 2 / strips
            if abs(x - distance) < moon:
                area += min(math.sqrt(1 - x**2), math.sqrt(moon**2 - (x - distance) ** 2)) * 2 * 2 / strips
        return area / math.pi * 100

    def time(self, t):
        return (self.start + datetime.timedelta(hours=t)).isoformat(timespec="seconds") + "Z"


def nasa_local_solar_eclipse(elements, place, coverage_at):
    seconds = [second / 3600 for second in range(int(-elements.HOURS * 3600), int(elements.HOURS * 3600) + 1)]
    inside = [t for t in seconds if (shadow := elements.at(t, place))[0] < shadow[1]]
    if not inside:
        return None
    maximum = min(inside, key=lambda t: elements.at(t, place)[0])
    result = {"begins": elements.time(inside[0]), "maximum": elements.time(maximum), "ends": elements.time(inside[-1])}
    if place is not None:
        result["coverage"] = round(elements.coverage(maximum, place), 1)
    if coverage_at is not None:
        moment = datetime.datetime.combine(elements.start.date(), datetime.time.fromisoformat(coverage_at))
        t = (moment - elements.start).total_seconds() / 3600
        result["coverageAt"] = {"time": elements.time(t), "coverage": round(elements.coverage(t, place), 1)}
    return result


def solar_eclipse_elements(date, kind):
    return SolarEclipseElements(date, fetch_text(NASA_ELEMENTS.format(date=date, type=kind)))


def nasa_local_solar_eclipses(cases):
    return [
        {
            "place": name,
            "date": day["date"],
            "eclipse": nasa_local_solar_eclipse(
                solar_eclipse_elements(datetime.datetime.fromisoformat(day["date"]), day["type"]),
                None if name == "worldwide" else place_named(cases, name),
                day.get("coverageAt"),
            ),
        }
        for name, days in cases["solarEclipses"]["nasaDays"].items()
        for day in days
    ]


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
    save_json("usno-lunar-eclipse-days.json", usno_days_of_each_place(cases, cases["lunarEclipseDays"]))
    save_json("usno-week-days.json", usno_days_of_each_place(cases, cases["weekDays"]))
    save_json("usno-first-and-last-years.json", usno_days_of_each_place(cases, cases["firstAndLastYears"]["days"]))
    save_json("usno-moon-phases.json", usno_moon_phases(cases))
    save_json("usno-solstices.json", usno_solstices(cases))
    save_json("usno-solar-eclipses.json", usno_solar_eclipses(cases))
    save_json("usno-more-solar-eclipses.json", usno_more_solar_eclipses(cases))
    save_json("sunrise-sunset-days.json", sunrise_sunset_days(cases))
    save_json("sunrise-sunset-light.json", sunrise_sunset_light(cases))
    save_json("sunrise-sunset-daylight.json", sunrise_sunset_daylight(cases))
    save_json("nasa-local-solar-eclipses.json", nasa_local_solar_eclipses(cases))
    save("nasa-lunar-eclipses.txt", nasa_catalog(NASA_LUNAR))
    save("nasa-solar-eclipses.txt", nasa_catalog(NASA_SOLAR))


if __name__ == "__main__":
    main()
