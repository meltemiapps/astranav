// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import Foundation

/// Celestial navigation formulas. Angles are in degrees unless a name says minutes (arcminutes).
enum NavMath {
    static func sind(_ d: Double) -> Double { sin(d * .pi / 180) }
    static func cosd(_ d: Double) -> Double { cos(d * .pi / 180) }
    static func normalized360(_ d: Double) -> Double {
        let r = d.truncatingRemainder(dividingBy: 360)
        return r < 0 ? r + 360 : r
    }

    /// Dip of the sea horizon in minutes: 1.76 × √(height of eye in metres).
    static func dipMinutes(heightOfEye metres: Double) -> Double { 1.76 * max(0, metres).squareRoot() }

    /// Mean refraction in minutes for 10 °C and 1010 mb, as used by the Nautical Almanac sight reduction procedure.
    static func refractionMinutes(apparentAltitude ha: Double) -> Double {
        60 * 0.0167 / tan((ha + 7.32 / (ha + 4.32)) * .pi / 180)
    }

    /// Parallax in altitude, in minutes.
    static func parallaxMinutes(horizontalParallax hp: Double, altitude: Double) -> Double { hp * cosd(altitude) }

    /// Computed altitude and true azimuth. Latitude north and declination north are positive; LHA is westward.
    static func reduce(latitude: Double, declination: Double, lha: Double) -> (hc: Double, zn: Double) {
        let s = sind(latitude) * sind(declination) + cosd(latitude) * cosd(declination) * cosd(lha)
        let north = cosd(latitude) * sind(declination) - sind(latitude) * cosd(declination) * cosd(lha)
        let east = -cosd(declination) * sind(lha)
        let hc = asin(min(1, max(-1, s))) * 180 / .pi
        let zn = abs(north) < 1e-12 && abs(east) < 1e-12 ? 0 : normalized360(atan2(east, north) * 180 / .pi)
        return (hc, zn)
    }

    /// LHA from GHA and longitude (east positive).
    static func lha(gha: Double, longitude: Double) -> Double { normalized360(gha + longitude) }
}

enum SightBody: String, CaseIterable, Identifiable {
    case sunLower, sunUpper, moonLower, moonUpper, star
    var id: String { rawValue }
    var isSun: Bool { self == .sunLower || self == .sunUpper }
    var isMoon: Bool { self == .moonLower || self == .moonUpper }
    /// +1 adds the semi-diameter (lower limb), -1 subtracts it (upper limb).
    var limbSign: Double {
        switch self {
        case .sunLower, .moonLower: 1
        case .sunUpper, .moonUpper: -1
        case .star: 0
        }
    }
}

/// Hs → Ha → Ho.
struct AltitudeCorrection: Equatable {
    var body: SightBody = .sunLower
    var sextantAltitude = 35.0 + 24.6 / 60
    /// Index error in minutes: positive on the arc (subtracted), negative off the arc (added).
    var indexErrorOnArc = 1.5
    var heightOfEye = 3.0
    /// Sun semi-diameter in minutes, from the almanac daily page.
    var sunSemiDiameter = 16.0
    /// Moon horizontal parallax in minutes, from the almanac daily page.
    var moonHorizontalParallax = 57.0

    var indexCorrection: Double { -indexErrorOnArc }
    var dipCorrection: Double { -NavMath.dipMinutes(heightOfEye: heightOfEye) }
    var apparentAltitude: Double { sextantAltitude + (indexCorrection + dipCorrection) / 60 }
    var refractionCorrection: Double { -NavMath.refractionMinutes(apparentAltitude: apparentAltitude) }
    var semiDiameterCorrection: Double {
        body.limbSign * (body.isMoon ? 0.2724 * moonHorizontalParallax : sunSemiDiameter)
    }
    var parallaxCorrection: Double {
        switch body {
        case .star: 0
        case .sunLower, .sunUpper: NavMath.parallaxMinutes(horizontalParallax: 0.15, altitude: apparentAltitude)
        case .moonLower, .moonUpper: NavMath.parallaxMinutes(horizontalParallax: moonHorizontalParallax, altitude: apparentAltitude)
        }
    }
    var observedAltitude: Double {
        apparentAltitude + (refractionCorrection + semiDiameterCorrection + parallaxCorrection) / 60
    }
}

/// One position line: azimuth and intercept from the assumed position.
struct PositionLine: Identifiable, Equatable {
    let id: Int
    var isOn = true
    var azimuth: Double
    /// Nautical miles, positive toward the body.
    var intercept: Double
}

enum FixSolver {
    /// Least-squares fix as an offset in nautical miles from the assumed position. Nil when the lines are too close to parallel.
    static func offset(of lines: [PositionLine]) -> (east: Double, north: Double)? {
        let used = lines.filter(\.isOn)
        guard used.count >= 2 else { return nil }
        var a = 0.0, b = 0.0, c = 0.0, d = 0.0, e = 0.0
        for l in used {
            let cs = NavMath.cosd(l.azimuth), sn = NavMath.sind(l.azimuth)
            a += cs * cs; b += cs * sn; c += sn * sn
            d += l.intercept * cs; e += l.intercept * sn
        }
        let g = a * c - b * b
        guard g > 0.01 else { return nil }
        return (east: (a * e - b * d) / g, north: (c * d - b * e) / g)
    }

    static func position(latitude: Double, longitude: Double, offset: (east: Double, north: Double)) -> (latitude: Double, longitude: Double) {
        (latitude + offset.north / 60, longitude + offset.east / (60 * NavMath.cosd(latitude)))
    }
}

enum NavFormat {
    /// 35.41 → 35° 24.6′ (rounded once, so minutes never show 60.0).
    static func angle(_ degrees: Double, locale: Locale = .current) -> String {
        let tenths = Int((abs(degrees) * 600).rounded())
        let m = tenths % 600
        let minutes = String(format: "%02d", m / 10) + (locale.decimalSeparator ?? ".") + "\(m % 10)"
        return "\(degrees < 0 && tenths > 0 ? "−" : "")\(tenths / 600)° \(minutes)′"
    }
    static func latitude(_ d: Double, locale: Locale = .current) -> String { angle(abs(d), locale: locale) + (d < 0 ? " S" : " N") }
    static func longitude(_ d: Double, locale: Locale = .current) -> String { angle(abs(d), locale: locale) + (d < 0 ? " W" : " E") }
    static func signedMinutes(_ m: Double, locale: Locale = .current) -> String {
        let r = (m * 10).rounded() / 10
        return (r < 0 ? "−" : "+") + String(format: "%.1f", locale: locale, abs(r)) + "′"
    }
    static func bearing(_ d: Double) -> String { String(format: "%03d°", Int(d.rounded()) % 360) }
    static func number(_ v: Double, digits: Int = 1, locale: Locale = .current) -> String { String(format: "%.\(digits)f", locale: locale, v) }
}
