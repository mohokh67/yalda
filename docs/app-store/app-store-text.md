# App Store text

Copy each text into the field with the same name in App Store Connect. The project owner approves all of it first. The number after each name is the length and the limit. The limits are from [App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information) and [Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information), read on 2026-12-31.

## Name (5 of 30)

Second choice, if the name is not available: `Yalda: Sun & Moon` (17 of 30).

```text
Yalda
```

## Subtitle (30 of 30)

```text
Sunrise, Sunset and Moon Phase
```

## Promotional text (150 of 170)

You can change this one without a new version.

```text
See when the Sun rises and sets, when Golden Hour starts and what the Moon looks like tonight. With widgets for your Home Screen and your Lock Screen.
```

## Keywords (96 of 100)

The limit is in bytes. The words of the name and the subtitle are not here, because [Apple says](https://developer.apple.com/app-store/search/) not to repeat them.

```text
golden hour,blue hour,twilight,daylight,eclipse,solstice,moonrise,moonset,widget,photo,astronomy
```

## Description (2405 of 4000)

Plain text only. App Store Connect does not accept formatting.

```text
Yalda shows when the Sun and the Moon rise and set, for any place you pick.

The main screen draws the arc of the Sun for today, with the next Sunrise or Sunset in large text. Below it you'll find Golden Hour and Blue Hour, the three stages of Twilight, Moonrise and Moonset, the Moon Phase and the next 7 days. At the end there's a list of what's coming up: the next Full Moon, the next Solstice, and the next Solar and Lunar Eclipse that you can see from that place if the sky is clear.

Find a place by city, postcode or address. Save as many as you like and swipe from one to the next. Times are always in the time zone of the place, and a small label tells you when that's not the time on your iPhone.

Planning a trip or a photo? Pick any date from 1900 to 2100.

WIDGETS

Today shows Sunrise, Sunset and Daylight. The wide one adds Golden Hour and the Moon Phase.
Week shows Sunrise, Sunset, Daylight and the Moon Phase for 7 days.
Moon shows the Moon Phase, how much of the Moon is lit, and the next Full Moon.
Next Event and Moon Phase go on your Lock Screen.

Each widget can have its own place.

FAR NORTH AND FAR SOUTH

In Tromsø the Sun stays down for weeks in winter. Yalda says so, and gives you the date of the next Sunrise. In summer it does the same for the next Sunset. South of the equator, the picture of the Moon is upside down, as the Moon looks from there.

WITHOUT THE INTERNET

Your iPhone calculates all the Sun and Moon data itself, so your saved places and widgets work in airplane mode. Yalda needs the internet only when you search for a place, and to get the name of your Current Location.

We compared Sunrise and Sunset in London, Tokyo and Sydney with the times of the US Naval Observatory, and the difference was less than a minute. A hill or a building can still hide the Sun from you for longer. Yalda doesn't show the weather.

FREE AND PRIVATE

Yalda is free. It has no account, no ads, no analytics and no tracking. The list of your saved places stays on your iPhone, though a backup of the phone can include it. When you search for a place, Apple processes what you type and what you select. Current Location is optional. If you add it, Yalda sends your position to Apple to get the name and time zone of that place.

Yalda works with VoiceOver, large text and Dark Mode.

The name comes from Yalda Night, the Iranian celebration of the longest night of the year.
```

## What's new (35 of 4000)

App Store Connect does not show this field for a first version. Keep the text only if it asks for it.

```text
This is the first version of Yalda.
```

## Review notes (950 of 4000)

The limit is in bytes.

```text
Yalda has no account and no sign-in, so there is nothing to log in to.

To see all screens: tap "Add a place", type a city such as London, and select it. Scroll down for all the data. "About Yalda" is the last button of the main screen.

Location is optional. Yalda asks for it only after a tap on "Use Current Location" or "Current Location" in the list of places. It uses the position to calculate the times of the Sun and the Moon, and sends it to Apple (MapKit) to get the name and time zone of the place. Without permission, all other functions work.

To see a day when the Sun does not rise, add Tromso in Norway and pick a date in December.

The app has widgets for the Home Screen (Today, Week, Moon) and for the Lock Screen (Next Event, Moon Phase).

The Sun and Moon data comes from Astronomy Engine, an open source library with the MIT license. The license is on the About screen. The library runs on the phone. There is no server of ours.
```

## Category

- Primary: Weather
- Secondary: Utilities

Yalda does not show weather, but Apple names tides as an example of Weather, and they are the example that is nearest to Sunrise and Moonrise. If that feels wrong, use Utilities as the primary category and Education as the secondary one, because Apple names astronomy as an example of Education. See [Choosing a category](https://developer.apple.com/app-store/categories/). This is a decision of the project owner.

## Addresses and names

| Field | Value |
| --- | --- |
| Support URL | [SUPPORT ADDRESS]. It must start with `https://` and lead to a page that says how to contact you. The page of the privacy policy can do this too |
| Marketing URL | Leave it empty |
| Privacy Policy URL | [PRIVACY POLICY ADDRESS] |
| Copyright | 2026 [OWNER NAME]. Use the year of the release |
| Primary language | English (U.K.), because the text uses "postcode" |
| Price | Free |
| Trader status for the EU | [YES OR NO]. The project owner must decide and declare it. See [Trader requirements](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements) |
| Contact for the review | [NAME, PHONE, EMAIL]. Only Apple sees it. Write the phone number with the country code |
| Content rights | No third-party content. Astronomy Engine is code with a license, not content |

## Age rating answers

Answer "No" or "None" to each question. The result is 4+.

| Group | Answer | Reason |
| --- | --- | --- |
| Parental controls, age assurance | No | The app has none |
| Unrestricted web access | No | Links open in the browser, not in the app |
| User-generated content, social media, messaging and chat | No | The app has no contact between users |
| Shared location | No | Other users cannot see a position |
| Advertising | No | The app has no ads |
| Mature themes, medical or wellness, sexuality, violence | None | The app shows only Sun and Moon data |
| Gambling, contests, loot boxes | None | The app has none |

Apple describes each question in [Age ratings values and definitions](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions).

## Screenshots

The folder [screenshots](screenshots) has them. The number in each name gives the order. Up to three of the first ones show in the search results.

| Folder | Field in App Store Connect | Needed |
| --- | --- | --- |
| `iphone-medium` (1206 x 2622) | iPhone with Dynamic Island, medium display | Yes. This set also has the widgets |
| `iphone-large` (1320 x 2868) | iPhone with Dynamic Island, large display | Upload it too. Apple's summary asks only for the medium set, but its table asks for a large one |
| `iphone-duo-outer` (1398 x 2034) | iPhone Duo, outer display | From April 2027. With Duo pictures, the App Store shows that the app is made for iPhone Duo |
| `iphone-duo-inner` (2853 x 2007) | iPhone Duo, inner display | The same |

They are pictures of the app and its widgets in the iOS 27.3 simulator, with nothing added. All except the Lock Screen show Saturday 10 July 2027 at 18:45 in London. For this, a copy of the app had a fixed clock. The Places, the calculation and the screens are the same as in the app. The sizes are from [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications).
