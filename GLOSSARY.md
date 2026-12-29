# Yalda

Yalda is an iPhone app that shows Sun and Moon events for a place. It does not show weather.

## Places

**Place**:
A point on Earth that the user wants data for. The user finds it by city, postcode or address.
_Avoid_: location, city, address

**Current Location**:
The Place where the phone is now. It is available only if the user gives GPS permission.
_Avoid_: my location, GPS location

## Sun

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
The time when the Sun is below the horizon but the sky is not fully dark. It occurs before Sunrise and after Sunset, and has three stages.

**Civil Twilight**:
The Twilight stage when the center of the Sun is from 0° to 6° below the horizon.

**Nautical Twilight**:
The Twilight stage when the center of the Sun is from 6° to 12° below the horizon.

**Astronomical Twilight**:
The Twilight stage when the center of the Sun is from 12° to 18° below the horizon.

**Golden Hour**:
The time when the center of the Sun is from 6° above to 4° below the horizon. It occurs in the morning and in the evening. It is not always one hour long, and it overlaps both Daylight and Civil Twilight.

**Blue Hour**:
The time when the center of the Sun is from 4° to 6° below the horizon. It comes before the morning Golden Hour and after the evening Golden Hour. It is part of Civil Twilight, and it is usually much shorter than one hour.

**Polar Night**:
A day when the Sun stays below the horizon all day. It has no Sunrise and no Sunset, but it can have Twilight.

**Midnight Sun**:
A day when the Sun stays above the horizon all day. It has no Sunrise and no Sunset.
_Avoid_: polar day

**Solstice**:
The moment when the Sun is at its farthest point north or south. It gives the longest or the shortest Daylight of the year.

## Days and events

**Today**:
The current calendar day at the Place, from midnight to midnight in the time zone of the Place. It is not the calendar day of the phone.

**Next Event**:
The first Sunrise or Sunset after the present moment. After Sunset, it is usually the Sunrise of the next day.

## Moon

**Moonrise**:
The moment when the top edge of the Moon appears above the horizon. Some days have no Moonrise.

**Moonset**:
The moment when the top edge of the Moon goes below the horizon. Some days have no Moonset.

**Moon Phase**:
The named shape of the lit part of the Moon, such as Waning Gibbous.

**Illumination**:
The percentage of the visible face of the Moon that is lit.
_Avoid_: brightness

**Full Moon**:
The exact moment when the Moon is opposite the Sun. It is one moment, not a full day, and it is the same moment for all Places.

## Eclipses

**Solar Eclipse**:
An event when the Moon covers all or part of the Sun. It is visible from only part of the Earth.

**Lunar Eclipse**:
An event when the dark inner shadow of the Earth covers all or part of the Moon. It is visible from each Place where the Moon is above the horizon. Yalda does not include penumbral eclipses, where only the faint outer shadow touches the Moon.

**Visible Eclipse**:
An eclipse that a person at the Place can see, if the sky is clear.
