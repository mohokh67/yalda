internal import AstronomyEngine
import Foundation

/// A Solar Eclipse or a Lunar Eclipse from its start to its end, also when the horizon hides a part of it.
struct EclipseCourse {
    let period: DateInterval
    /// When most of the Sun or the Moon is covered.
    let maximum: Date
    /// What a person sees at a moment in `period`. The coverage is from 0 to 1.
    let view: (Date) -> (kind: SkyReport.Eclipse.Kind, coverage: Double?)
}

extension EclipseCourse {
    /// All Solar Eclipses at the Place, or on Earth when there is no Place, from one that ends after `start`.
    /// There is no last one. The Sun can be below the horizon.
    ///
    /// Do not use `Astronomy_SearchLocalSolarEclipse`. It ignores an eclipse when the Sun is below the
    /// horizon at its start and at its end. But on a short winter day, the Sun can be up between them, as in
    /// Srednekolymsk on 6 January 2019.
    static func solar(from start: Date, at place: Place?) -> some Sequence<EclipseCourse> {
        let observer = place.map(astro_observer_t.init)
        // An eclipse is much shorter than one day.
        return sequence(first: Astronomy_SearchGlobalSolarEclipse(astro_time_t(start - 24 * 3600))) {
            Astronomy_NextGlobalSolarEclipse($0.peak)
        }.lazy.compactMap { eclipse in
            require(eclipse.status)
            guard let observer else { return EclipseCourse(worldwide: eclipse) }
            return EclipseCourse(eclipse, seenFrom: observer)
        }
    }

    /// `nil` when the shadow of the Moon does not reach the observer.
    private init?(_ eclipse: astro_global_solar_eclipse_t, seenFrom observer: astro_observer_t) {
        let discs = { Discs.sunAndMoon(at: $0, seenFrom: observer) }
        // The eclipse at a Place is a part of the one on Earth, so its maximum is less than `reach` away.
        let step = 1.0
        maximum = firstMoment(from: eclipse.peak.date - reach, to: eclipse.peak.date + reach, precision: 1) {
            discs($0 + step).distance > discs($0).distance
        }
        guard discs(maximum).isCovered else { return nil }
        period = Self.period(around: maximum, discs: discs)
        view = { moment in
            let discs = discs(moment)
            return (discs.kind, discs.coverage)
        }
    }

    private init(worldwide eclipse: astro_global_solar_eclipse_t) {
        let maximum = eclipse.peak.date
        self.maximum = maximum
        period = Self.period(around: maximum, discs: Discs.sunAndMoonWorldwide)
        let kind: SkyReport.Eclipse.Kind =
            switch eclipse.kind {
            case ECLIPSE_TOTAL: .total
            case ECLIPSE_ANNULAR: .annular
            // The library looks only at the center of the shadow. When the center misses the Earth, its
            // edge can still touch the Earth near a pole. This occurs 3 times from 2001 to 2100.
            default: Discs.sunAndMoonWorldwide(at: maximum).kind
            }
        // The coverage is different at each Place.
        view = { _ in (kind, nil) }
    }

    private static func period(around maximum: Date, discs: (Date) -> Discs) -> DateInterval {
        DateInterval(
            start: firstMoment(from: maximum - reach, to: maximum, precision: 1) { discs($0).isCovered },
            end: firstMoment(from: maximum, to: maximum + reach, precision: 1) { !discs($0).isCovered }
        )
    }

    /// All Lunar Eclipses, from one that ends after `start`. There is no last one.
    static func lunar(from start: Date) -> some Sequence<EclipseCourse> {
        // An eclipse is much shorter than one day.
        sequence(first: Astronomy_SearchLunarEclipse(astro_time_t(start - 24 * 3600))) {
            Astronomy_NextLunarEclipse($0.peak)
        }.lazy.compactMap { eclipse in
            require(eclipse.status)
            return eclipse.kind == ECLIPSE_PENUMBRAL ? nil : EclipseCourse(eclipse)
        }
    }

    private init(_ eclipse: astro_lunar_eclipse_t) {
        let maximum = eclipse.peak.date
        self.maximum = maximum
        let period = DateInterval(start: maximum - eclipse.sd_partial * 60, duration: 2 * eclipse.sd_partial * 60)
        self.period = period
        view = { moment in
            let isTotal = abs(moment.timeIntervalSince(maximum)) < eclipse.sd_total * 60
            return (isTotal ? .total : .partial, Discs.moonAndShadow(at: moment, start: period.start).coverage)
        }
    }
}

/// More than half of the longest Solar Eclipse on Earth. In this time around a New Moon, the distance between
/// the Sun and the Moon becomes only smaller and then only larger.
private let reach = 4.8 * 3600
