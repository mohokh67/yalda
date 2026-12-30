// PROTOTYPE, throwaway. Issue #3.
// Fixed sample data. All three designs show exactly these values.
// The values were calculated once for the real Place and date, so they are believable. The app calculates nothing.

import Foundation

/// Minutes after midnight, in the time zone of the Place.
typealias Minute = Int

extension Minute {
    var clock: String { String(format: "%02d:%02d", self / 60, self % 60) }
    static func at(_ hour: Int, _ minute: Int) -> Minute { hour * 60 + minute }
}

struct Period: Hashable {
    let start: Minute
    let end: Minute
    var text: String { "\(start.clock)–\(end.clock)" }
    func contains(_ minute: Minute) -> Bool { (start..<end).contains(minute) }
}

enum SampleCase: String, CaseIterable, Identifiable {
    case day, evening, polar, noplace
    var id: Self { self }
    var title: String {
        switch self {
        case .day: "Normal day"
        case .evening: "After Sunset"
        case .polar: "Polar Night"
        case .noplace: "No Place"
        }
    }
}

struct MoonData {
    let phase: String
    let illumination: Int
    /// 0 is New Moon, 180 is Full Moon.
    let angle: Double
}

struct WeekDay: Identifiable {
    let weekday: String
    let day: Int
    let sunrise: Minute?
    let sunset: Minute?
    let daylight: String?
    let civil: Period
    let golden: Period?
    let moon: MoonData
    var id: Int { day }
}

struct Upcoming {
    let day: String
    let year: String?
    let time: String
    let detail: String
}

/// Everything that needs a Place.
struct SunData {
    let place: String
    let zoneNote: String?
    let now: Minute
    let latitude: Double
    let declination: Double
    let solarNoon: Minute
    let sunrise: Minute?
    let sunset: Minute?
    let daylight: String?
    let daylightChange: String?
    /// Sunrise of the next day, if it is the Next Event.
    let sunriseTomorrow: Minute?
    let countdown: String
    let countdownLong: String
    let golden: [Period]
    let blue: [Period]
    let civil: Period
    let nautical: Period
    let astronomical: Period
    let moonrise: Minute?
    let moonset: Minute?
    let week: [WeekDay]

    /// Height of the center of the Sun in degrees. Only for the drawing of the Sun arc.
    func altitude(at minute: Double) -> Double {
        let r = Double.pi / 180
        let hour = (minute - Double(solarNoon)) / 4 * r
        let s = sin(latitude * r) * sin(declination * r) + cos(latitude * r) * cos(declination * r) * cos(hour)
        return asin(s) / r
    }
    var altitudeNow: Double { altitude(at: Double(now)) }

    var isPolarNight: Bool { sunrise == nil }
    var isSunUp: Bool {
        guard let sunrise, let sunset else { return false }
        return now >= sunrise && now < sunset
    }
}

struct Report {
    let weekday: String
    let weekdayShort: String
    let day: String
    let dayShort: String
    let year: String
    let sun: SunData?
    let moon: MoonData
    let fullMoon: Upcoming
    let solstice: Upcoming
    let solarEclipse: Upcoming
    let lunarEclipse: Upcoming

    static let nextSunriseInPolarNight = (day: "Friday 15 January", short: "Fri 15 Jan", year: "2027", countdown: "in 29 days")
    static let places = ["London", "Tromsø", "Tokyo"]
}

extension Report {
    static func sample(_ sample: SampleCase) -> Report {
        switch sample {
        case .day: london(now: .at(14, 20), sunriseTomorrow: nil, countdown: "in 3 h 50 min", long: "in 3 hours 50 minutes")
        case .evening: london(now: .at(18, 36), sunriseTomorrow: .at(6, 6), countdown: "in 11 h 30 min", long: "in 11 hours 30 minutes")
        case .polar: tromso
        case .noplace: noPlace
        }
    }

    private static let march18Moon = MoonData(phase: "Waxing Gibbous", illumination: 80, angle: 127)
    private static let marchFullMoon = Upcoming(day: "Mon 22 March", year: nil, time: "10:44", detail: "")
    private static let juneSolstice = Upcoming(day: "Mon 21 June", year: nil, time: "15:11", detail: "Longest Daylight of the year")

    private static func london(now: Minute, sunriseTomorrow: Minute?, countdown: String, long: String) -> Report {
        Report(
            weekday: "Thursday", weekdayShort: "Thu", day: "18 March", dayShort: "18 Mar", year: "2027",
            sun: SunData(
                place: "London", zoneNote: nil, now: now,
                latitude: 51.5, declination: -0.93, solarNoon: .at(12, 9),
                sunrise: .at(6, 9), sunset: .at(18, 10), daylight: "12 h 1 min", daylightChange: "+3 min 58 s",
                sunriseTomorrow: sunriseTomorrow, countdown: countdown, countdownLong: long,
                golden: [Period(start: .at(5, 48), end: .at(6, 53)), Period(start: .at(17, 26), end: .at(18, 30))],
                blue: [Period(start: .at(5, 35), end: .at(5, 48)), Period(start: .at(18, 30), end: .at(18, 43))],
                civil: Period(start: .at(5, 35), end: .at(18, 43)),
                nautical: Period(start: .at(4, 56), end: .at(19, 22)),
                astronomical: Period(start: .at(4, 16), end: .at(20, 3)),
                moonrise: .at(13, 2), moonset: .at(4, 30),
                week: [
                    londonDay("Thu", 18, (6, 9), (18, 10), "12 h 1 min", (5, 35), (18, 43), march18Moon),
                    londonDay("Fri", 19, (6, 6), (18, 11), "12 h 5 min", (5, 33), (18, 45), MoonData(phase: "Waxing Gibbous", illumination: 89, angle: 141)),
                    londonDay("Sat", 20, (6, 4), (18, 13), "12 h 9 min", (5, 31), (18, 46), MoonData(phase: "Waxing Gibbous", illumination: 95, angle: 154)),
                    londonDay("Sun", 21, (6, 2), (18, 15), "12 h 13 min", (5, 28), (18, 48), MoonData(phase: "Waxing Gibbous", illumination: 99, angle: 168)),
                    londonDay("Mon", 22, (5, 59), (18, 17), "12 h 17 min", (5, 26), (18, 50), MoonData(phase: "Full Moon", illumination: 100, angle: 180)),
                    londonDay("Tue", 23, (5, 57), (18, 18), "12 h 21 min", (5, 24), (18, 52), MoonData(phase: "Waning Gibbous", illumination: 98, angle: 194)),
                    londonDay("Wed", 24, (5, 55), (18, 20), "12 h 25 min", (5, 21), (18, 53), MoonData(phase: "Waning Gibbous", illumination: 95, angle: 206)),
                ]
            ),
            moon: march18Moon,
            fullMoon: marchFullMoon,
            solstice: juneSolstice,
            solarEclipse: Upcoming(day: "Mon 2 August", year: nil, time: "10:00", detail: "Partial, 42% of the Sun covered"),
            lunarEclipse: Upcoming(day: "Wed 12 January", year: "2028", time: "04:13", detail: "Partial, 3% of the Moon covered")
        )
    }

    private static func londonDay(
        _ weekday: String, _ day: Int, _ rise: (Int, Int), _ set: (Int, Int), _ daylight: String,
        _ civilStart: (Int, Int), _ civilEnd: (Int, Int), _ moon: MoonData
    ) -> WeekDay {
        WeekDay(
            weekday: weekday, day: day,
            sunrise: .at(rise.0, rise.1), sunset: .at(set.0, set.1), daylight: daylight,
            civil: Period(start: .at(civilStart.0, civilStart.1), end: .at(civilEnd.0, civilEnd.1)),
            golden: nil, moon: moon
        )
    }

    private static let december17Moon = MoonData(phase: "First Quarter", illumination: 52, angle: 93)

    private static let tromso = Report(
        weekday: "Thursday", weekdayShort: "Thu", day: "17 December", dayShort: "17 Dec", year: "2026",
        sun: SunData(
            place: "Tromsø", zoneNote: "Tromsø time, 1 hour ahead of your iPhone", now: .at(11, 10),
            latitude: 69.65, declination: -23.36, solarNoon: .at(11, 40),
            sunrise: nil, sunset: nil, daylight: nil, daylightChange: nil,
            sunriseTomorrow: nil, countdown: "", countdownLong: "",
            golden: [Period(start: .at(10, 25), end: .at(12, 56))],
            blue: [Period(start: .at(9, 28), end: .at(10, 25)), Period(start: .at(12, 56), end: .at(13, 53))],
            civil: Period(start: .at(9, 28), end: .at(13, 53)),
            nautical: Period(start: .at(7, 44), end: .at(15, 37)),
            astronomical: Period(start: .at(6, 25), end: .at(16, 55)),
            moonrise: .at(11, 28), moonset: nil,
            week: [
                tromsoDay("Thu", 17, (9, 28), (13, 53), (10, 25), (12, 56), december17Moon),
                tromsoDay("Fri", 18, (9, 29), (13, 53), (10, 26), (12, 55), MoonData(phase: "Waxing Gibbous", illumination: 63, angle: 105)),
                tromsoDay("Sat", 19, (9, 30), (13, 53), (10, 28), (12, 55), MoonData(phase: "Waxing Gibbous", illumination: 73, angle: 117)),
                tromsoDay("Sun", 20, (9, 31), (13, 53), (10, 29), (12, 55), MoonData(phase: "Waxing Gibbous", illumination: 82, angle: 130)),
                tromsoDay("Mon", 21, (9, 31), (13, 53), (10, 30), (12, 55), MoonData(phase: "Waxing Gibbous", illumination: 90, angle: 143)),
                tromsoDay("Tue", 22, (9, 32), (13, 54), (10, 30), (12, 55), MoonData(phase: "Waxing Gibbous", illumination: 96, angle: 157)),
                tromsoDay("Wed", 23, (9, 32), (13, 54), (10, 30), (12, 56), MoonData(phase: "Waxing Gibbous", illumination: 99, angle: 171)),
            ]
        ),
        moon: december17Moon,
        fullMoon: Upcoming(day: "Thu 24 December", year: nil, time: "02:29", detail: ""),
        solstice: Upcoming(day: "Mon 21 December", year: nil, time: "21:50", detail: "The Sun is farthest south"),
        solarEclipse: Upcoming(day: "Tue 12 June", year: "2029", time: "05:21", detail: "Partial, 17% of the Sun covered"),
        lunarEclipse: Upcoming(day: "Wed 12 January", year: "2028", time: "05:13", detail: "Partial, 3% of the Moon covered")
    )

    private static func tromsoDay(
        _ weekday: String, _ day: Int, _ civilStart: (Int, Int), _ civilEnd: (Int, Int),
        _ goldenStart: (Int, Int), _ goldenEnd: (Int, Int), _ moon: MoonData
    ) -> WeekDay {
        WeekDay(
            weekday: weekday, day: day, sunrise: nil, sunset: nil, daylight: nil,
            civil: Period(start: .at(civilStart.0, civilStart.1), end: .at(civilEnd.0, civilEnd.1)),
            golden: Period(start: .at(goldenStart.0, goldenStart.1), end: .at(goldenEnd.0, goldenEnd.1)),
            moon: moon
        )
    }

    private static let noPlace = Report(
        weekday: "Thursday", weekdayShort: "Thu", day: "18 March", dayShort: "18 Mar", year: "2027",
        sun: nil,
        moon: march18Moon,
        fullMoon: marchFullMoon,
        solstice: Upcoming(day: "Mon 21 June", year: nil, time: "15:11", detail: "The Sun is farthest north"),
        solarEclipse: Upcoming(day: "Mon 2 August", year: nil, time: "11:07", detail: "Total. Spain, North Africa, Middle East"),
        lunarEclipse: Upcoming(day: "Wed 12 January", year: "2028", time: "04:13", detail: "Partial. Americas, Europe, Africa")
    )
}
