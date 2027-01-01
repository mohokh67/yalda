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

## The privacy policy

The policy is online at [koolstuff.app/products/yalda/privacy](https://koolstuff.app/products/yalda/privacy/) since 2027-01-01. [privacy-policy.html](privacy-policy.html) is the same page, without the link to the icon of the website. It is not legal advice.

Apple needs the address in App Store Connect and a link [in the app too](https://developer.apple.com/app-store/review/guidelines/#5.1.1). The link is on the About screen. An app that is on a phone keeps its link, so do not remove the page or change its address.

If you change the policy, change its date, the file here and the page online together. Two parts need care:

- The policy promises to delete the emails of a person who asks for it.
- [Guideline 5.1.1](https://developer.apple.com/app-store/review/guidelines/#5.1.1) wants the policy to confirm that a company that gets the data protects it equally well. The policy says that Apple handles it under its own policy. If App Review asks for more, this is the part to change.

The page names "the developer of koolstuff.app", because the project owner does not want a personal name or a personal email address in this repository.
