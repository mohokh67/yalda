import SwiftUI

extension Text {
    /// "7 h 54 min", or "54 min" when it is less than one hour. VoiceOver reads the full words.
    init(hoursAndMinutes seconds: TimeInterval) {
        self = Text(verbatim: seconds.hoursAndMinutes)
            .accessibilityLabel(Text(verbatim: seconds.hoursAndMinutesInWords))
    }

    /// The change of Daylight, such as "+3 min 58 s".
    init(daylightChange seconds: TimeInterval) {
        guard seconds != 0 else {
            self = Text("No change")
            return
        }
        let (minutes, rest) = Int(abs(seconds)).quotientAndRemainder(dividingBy: 60)
        let sign = seconds > 0 ? "+" : "\u{2212}"
        let words = abs(seconds).words([.minutes, .seconds])
        let text = minutes == 0 ? Text("\(sign)\(rest) s") : Text("\(sign)\(minutes) min \(rest) s")
        let label =
            seconds > 0
            ? Text("\(words) longer than the day before")
            : Text("\(words) shorter than the day before")
        self = text.accessibilityLabel(label)
    }
}

extension TimeInterval {
    /// "7 h 54 min", or "54 min" when it is less than one hour.
    var hoursAndMinutes: String {
        let (hours, minutes) = Int(self / 60).quotientAndRemainder(dividingBy: 60)
        return hours == 0 ? String(localized: "\(minutes) min") : String(localized: "\(hours) h \(minutes) min")
    }

    /// Such as "3 hours, 50 minutes".
    var hoursAndMinutesInWords: String { words([.hours, .minutes]) }

    /// Such as "7h 54m", for a narrow column. VoiceOver needs `hoursAndMinutesInWords`.
    var narrowHoursAndMinutes: String { words([.hours, .minutes], width: .narrow) }

    fileprivate func words(
        _ units: Set<Duration.UnitsFormatStyle.Unit>, width: Duration.UnitsFormatStyle.UnitWidth = .wide
    ) -> String {
        Duration.seconds(self).formatted(.units(allowed: units, width: width))
    }
}
