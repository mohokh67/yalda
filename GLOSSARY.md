# Yalda

Yalda is an iPhone app that shows Sun and Moon events for a place. It does not show weather.

## Language

### Places

**Place**:
A point on Earth that the user wants data for. The user finds it by city, postcode or address.
_Avoid_: location, city, address

**Current Location**:
The Place where the phone is now. It is available only if the user gives GPS permission. Without a new position, it is the last known position. It can have no name, because only the internet gives it.
_Avoid_: my location, GPS location

### Sun

**Sunrise**:
The moment when the top edge of the Sun appears above the horizon.

**Sunset**:
The moment when the top edge of the Sun goes below the horizon.

**Daylight**:
The length of time from Sunrise to Sunset on one day. Twilight is not part of Daylight.
_Avoid_: day length, daytime

**Daylight Change**:
The difference between the Daylight of one day and the Daylight of the day before.

**Twilight**:
The time before Sunrise and after Sunset when the sky is not fully dark. It has three stages: Civil, Nautical and Astronomical.

**Civil Twilight**:
The Twilight stage from the moment when the center of the Sun is 6° below the horizon to Sunrise, and from Sunset to 6° below the horizon.

**Nautical Twilight**:
The Twilight stage when the center of the Sun is from 6° to 12° below the horizon.

**Astronomical Twilight**:
The Twilight stage when the center of the Sun is from 12° to 18° below the horizon.

**Full Darkness**:
The time when the center of the Sun is more than 18° below the horizon. It comes between the evening and the morning Astronomical Twilight. Some summer nights do not have it.
_Avoid_: night

**Golden Hour**:
The time when the center of the Sun is from 6° above to 4° below the horizon, in the morning and in the evening. It overlaps Daylight and Civil Twilight, and it is not always one hour long.

**Blue Hour**:
The part of Civil Twilight when the center of the Sun is from 4° to 6° below the horizon. It comes before the morning Golden Hour and after the evening Golden Hour.

**Polar Night**:
A day when the Sun stays below the horizon all day. It has no Sunrise and no Sunset, but it can have Twilight.

**Midnight Sun**:
A day when the Sun stays above the horizon all day. It has no Sunrise and no Sunset.
_Avoid_: polar day

**Solstice**:
The moment when the Sun is at its farthest point north or south. It gives the longest or the shortest Daylight of the year, but not close to the equator, and not where it is in a Midnight Sun or a Polar Night of many days.

### Days and events

**Yalda Night**:
The evening before 1 Dey, the first day of the tenth month of the Persian calendar. Persians celebrate the longest night of the year on it. From 1960 to 2100, it is on 20 or 21 December, and it is the same date at each Place. It is not the longest night at the Place, which can be one day later, or in June in the Southern Hemisphere.
_Avoid_: winter solstice, Yalda (this is the app)

**Today**:
The current calendar day at the Place, from midnight to midnight in the time zone of the Place. It is not the calendar day of the phone.

**Next Event**:
The first Sunrise or Sunset after the present moment. After Sunset, it is usually the Sunrise of the next day.

### Moon

**Moonrise**:
The moment when the top edge of the Moon appears above the horizon. Some days have no Moonrise.

**Moonset**:
The moment when the top edge of the Moon goes below the horizon. Some days have no Moonset.

**Moon Phase**:
The named shape of the lit part of the Moon, such as Waning Gibbous. New Moon, First Quarter, Full Moon and Last Quarter are moments. A day has one of these four names only when that moment is on the day.

**Illumination**:
The percentage of the visible face of the Moon that is lit.
_Avoid_: brightness

**Full Moon**:
The exact moment when the Moon is opposite the Sun. It is one moment, not a full day, and it is the same moment for all Places.

### Eclipses

**Solar Eclipse**:
An event when the Moon covers all or part of the Sun. It is visible from only part of the Earth.

**Lunar Eclipse**:
An event when the dark inner shadow of the Earth covers all or part of the Moon. An eclipse where only the faint outer shadow touches the Moon (a penumbral eclipse) is not a Lunar Eclipse in Yalda.

**Visible Eclipse**:
An eclipse that a person at the Place can see, if the sky is clear. At least a part of it is above the horizon. Its type is the one that the person sees: a total eclipse is only partial in many Places.

**Coverage**:
The percentage of the visible area of the Sun or the Moon that is covered in an eclipse. NASA also gives a magnitude, which is a part of the diameter and not of the area.
_Avoid_: magnitude, obscuration
