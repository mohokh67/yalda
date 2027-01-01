# App Privacy answers and the privacy policy

## The App Privacy answers

App Store Connect asks: "Do you or your third-party partners collect data from this app?"

Answer: **No, we do not collect data from this app.** The App Store then shows "Data Not Collected". The project owner decided this on 2026-12-31.

The reasons are in Apple's [App privacy details](https://developer.apple.com/app-store/app-privacy-details/), read on 2026-12-31.

| What Yalda does | What Apple says |
| --- | --- |
| It calculates the data and saves the list of Places on the phone | "Data that is processed only on device is not 'collected' and does not need to be disclosed in your answers." |
| It sends the search text, the selected result and the position of Current Location to Apple through MapKit | To "collect" is to send data off the device "in a way that allows you and/or your third-party partners to access it" for longer than the request needs. We never get this data. About MapKit, the page says: "You are not responsible for disclosing data collected by Apple." |
| It has no ads, analytics, tracking or outside service | There is nothing to declare |

The careful choice is to declare Precise Location and Search History for "App Functionality", not linked to the user and not used for tracking. The location is "precise", because Yalda does not round the position that it gets. The page does not ask for this choice, and the App Store would then show that Yalda collects data that only Apple gets.

If a later version sends data to a different service, change the answers, the policy, the description and the review notes in [app-store-text.md](app-store-text.md), `Shared/PrivacyInfo.xcprivacy` and `Yalda/AboutScreen.swift` together.

## Before the policy goes online

[privacy-policy.html](privacy-policy.html) is a draft and not legal advice. The project owner must:

1. Read it and approve it.
2. Make sure that `support@koolstuff.app` gets email, and change the date if the policy changes before it goes online. The page names "the developer of koolstuff.app", because the project owner does not want a personal name or a personal email address in this repository.
3. Keep the promise about email, or change that paragraph.
4. Decide if the text about Apple is enough. [Guideline 5.1.1](https://developer.apple.com/app-store/review/guidelines/#5.1.1) wants the policy to confirm that a company that gets the data protects it equally well. The draft says that Apple handles it under its own policy.
5. Put it at a public address. The page can also be the Support URL, because it has a contact address.
6. Put the address into App Store Connect, and into the app as described below.

## Where to put it

Apple needs an address that anyone can open. This repository is private, so a link to the file here does not work. The page goes to `koolstuff.app`, which the project owner owns. Issue #34 tracks this.

## The link in the app

Apple needs a link to the policy [in the app too](https://developer.apple.com/app-store/review/guidelines/#5.1.1). When the address exists, add this line at the end of `Section("Privacy")` in `Yalda/AboutScreen.swift`, after the sentence about Current Location. Do this before the build for the App Store. The text also needs a comment for the translator in `Shared/Localizable.xcstrings`.

```swift
Link("Privacy policy", destination: URL(string: "[PRIVACY POLICY ADDRESS]")!)
```
