// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import XCTest
@testable import AstraNav

final class NavMathTests: XCTestCase {
    private let en = Locale(identifier: "en_GB")

    func testDipMatchesAlmanacTable() {
        XCTAssertEqual(NavMath.dipMinutes(heightOfEye: 3), 3.0, accuracy: 0.06)
        XCTAssertEqual(NavMath.dipMinutes(heightOfEye: 10), 5.6, accuracy: 0.06)
        XCTAssertEqual(NavMath.dipMinutes(heightOfEye: 0), 0)
    }
    /// Bennett's formula with its second-order term is good to about 0.015′; the almanac's short form should stay within 0.1′ of it.
    func testRefractionAgreesWithRefinedBennettFormula() {
        for ha in stride(from: 5.0, through: 90, by: 1) {
            let r = 1 / tan((ha + 7.31 / (ha + 4.4)) * .pi / 180)
            let refined = r - 0.06 * sin((14.7 * r + 13) * .pi / 180)
            XCTAssertEqual(NavMath.refractionMinutes(apparentAltitude: ha), refined, accuracy: 0.1, "\(ha)°")
        }
        XCTAssertEqual(NavMath.refractionMinutes(apparentAltitude: 45), 1.0, accuracy: 0.05)
        XCTAssertEqual(NavMath.refractionMinutes(apparentAltitude: 0), 34, accuracy: 1)
    }
    func testSunLowerLimb() {
        var c = AltitudeCorrection()
        c.body = .sunLower; c.sextantAltitude = 31; c.indexErrorOnArc = 0; c.heightOfEye = 0; c.sunSemiDiameter = 16.15
        XCTAssertEqual((c.observedAltitude - 31) * 60, 14.7, accuracy: 0.1)
    }
    func testUpperLimbSubtractsAndStarIgnoresSemiDiameter() {
        var c = AltitudeCorrection()
        c.body = .sunUpper; XCTAssertEqual(c.semiDiameterCorrection, -16)
        c.body = .star; XCTAssertEqual(c.semiDiameterCorrection, 0); XCTAssertEqual(c.parallaxCorrection, 0)
        c.body = .moonLower; c.moonHorizontalParallax = 60; XCTAssertEqual(c.semiDiameterCorrection, 16.34, accuracy: 0.01)
    }
    func testIndexErrorOnArcIsTakenOff() {
        var c = AltitudeCorrection(); c.heightOfEye = 0; c.sextantAltitude = 40
        c.indexErrorOnArc = 2; XCTAssertEqual(c.apparentAltitude, 40 - 2.0 / 60, accuracy: 1e-9)
        c.indexErrorOnArc = -2; XCTAssertEqual(c.apparentAltitude, 40 + 2.0 / 60, accuracy: 1e-9)
    }

    func testReductionAnalyticCases() {
        XCTAssertEqual(NavMath.reduce(latitude: 40, declination: 10, lha: 0).hc, 60, accuracy: 1e-9)
        XCTAssertEqual(NavMath.reduce(latitude: 40, declination: 10, lha: 0).zn, 180, accuracy: 1e-9)
        XCTAssertEqual(NavMath.reduce(latitude: 10, declination: 40, lha: 0).zn, 0, accuracy: 1e-9)
        XCTAssertEqual(NavMath.reduce(latitude: 52, declination: 90, lha: 123).hc, 52, accuracy: 1e-9)
        XCTAssertEqual(NavMath.reduce(latitude: 0, declination: 0, lha: 60).hc, 30, accuracy: 1e-9)
        XCTAssertEqual(NavMath.reduce(latitude: 0, declination: 0, lha: 60).zn, 270, accuracy: 1e-9)
        XCTAssertEqual(NavMath.reduce(latitude: 0, declination: 0, lha: 300).zn, 90, accuracy: 1e-9)
    }
    /// Compares the formula with a separate great-circle calculation from position to GP.
    func testReductionAgreesWithVectors() {
        for lat in stride(from: -75.0, through: 75, by: 25) { for dec in stride(from: -60.0, through: 60, by: 20) { for lha in stride(from: 5.0, to: 360, by: 35) {
            func v(_ la: Double, _ lo: Double) -> SIMD3<Double> { [cos(la * .pi / 180) * cos(lo * .pi / 180), cos(la * .pi / 180) * sin(lo * .pi / 180), sin(la * .pi / 180)] }
            let me = v(lat, 0), gp = v(dec, -lha)
            let d = (me - gp) * (me - gp), chord = (d.x + d.y + d.z).squareRoot()
            let zenithDistance = 2 * asin(min(1, chord / 2)) * 180 / .pi
            let r = NavMath.reduce(latitude: lat, declination: dec, lha: lha)
            XCTAssertEqual(r.hc, 90 - zenithDistance, accuracy: 1e-6)
            let east = v(0, 90), north = v(lat + 90, 0)
            let e = (gp * east).sum(), n = (gp * north).sum()
            guard e * e + n * n > 1e-12 else { continue }      // straight overhead or underfoot: no azimuth
            XCTAssertEqual(cos(r.zn * .pi / 180), n / (e * e + n * n).squareRoot(), accuracy: 1e-9)
            XCTAssertEqual(sin(r.zn * .pi / 180), e / (e * e + n * n).squareRoot(), accuracy: 1e-9)
        } } }
    }
    func testLHA() {
        XCTAssertEqual(NavMath.lha(gha: 50, longitude: -20), 30)
        XCTAssertEqual(NavMath.lha(gha: 350, longitude: 20), 10)
        XCTAssertEqual(NavMath.lha(gha: 10, longitude: -20), 350)
    }

    func testFixFromTwoLines() throws {
        let f = try XCTUnwrap(FixSolver.offset(of: [.init(id: 1, azimuth: 0, intercept: 5), .init(id: 2, azimuth: 90, intercept: -3)]))
        XCTAssertEqual(f.north, 5, accuracy: 1e-9); XCTAssertEqual(f.east, -3, accuracy: 1e-9)
        let p = FixSolver.position(latitude: 60, longitude: 10, offset: (east: 30, north: 60))
        XCTAssertEqual(p.latitude, 61, accuracy: 1e-9); XCTAssertEqual(p.longitude, 11, accuracy: 1e-9)
    }
    func testNoFixFromParallelOrSingleLines() {
        XCTAssertNil(FixSolver.offset(of: [.init(id: 1, azimuth: 10, intercept: 5), .init(id: 2, azimuth: 190, intercept: 2)]))
        XCTAssertNil(FixSolver.offset(of: [.init(id: 1, azimuth: 10, intercept: 5), .init(id: 2, isOn: false, azimuth: 90, intercept: 2)]))
    }
    func testThreeLineFixLiesOnAllLinesWhenConsistent() throws {
        let e = 4.0, n = -7.0
        let lines = [20.0, 140, 260].enumerated().map { PositionLine(id: $0.offset, azimuth: $0.element, intercept: e * NavMath.sind($0.element) + n * NavMath.cosd($0.element)) }
        let f = try XCTUnwrap(FixSolver.offset(of: lines))
        XCTAssertEqual(f.east, e, accuracy: 1e-9); XCTAssertEqual(f.north, n, accuracy: 1e-9)
    }
    func testFormatting() {
        XCTAssertEqual(NavFormat.angle(35.41, locale: en), "35° 24.6′")
        XCTAssertEqual(NavFormat.angle(35.9999, locale: en), "36° 00.0′")
        XCTAssertEqual(NavFormat.latitude(-5.5, locale: en), "5° 30.0′ S")
        XCTAssertEqual(NavFormat.bearing(359.7), "000°")
        XCTAssertEqual(NavFormat.signedMinutes(-1.04, locale: en), "−1.0′")
        XCTAssertEqual(NavFormat.angle(35.41, locale: Locale(identifier: "el_GR")), "35° 24,6′")
    }
}
