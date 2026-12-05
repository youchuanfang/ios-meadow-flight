import XCTest

final class MeadowFlightUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testControlsAndFormations() throws {
        try exerciseControls(recording: false)
    }

    func testDemonstration() throws {
        try exerciseControls(recording: true)
    }

    private func exerciseControls(recording: Bool) throws {
        let app = XCUIApplication()
        app.launch()
        let scene = app.switches["sceneSwitch"]
        let randomSpeed = app.switches["randomSpeedSwitch"]
        let play = app.buttons["playbackButton"]
        let slider = app.sliders["speedSlider"]
        let stepper = app.steppers["speedStepper"]
        let speed = app.staticTexts["speedValue"]
        let sceneValue = app.staticTexts["sceneValue"]
        let modeValue = app.staticTexts["modeValue"]
        XCTAssertTrue(scene.waitForExistence(timeout: 10))

        func observe(birds: Bool, random: Bool, playing: Bool, rate: String,
                     cycle: Double, hold: TimeInterval) throws {
            XCTAssertEqual(speed.label, "\(rate) 次/秒")
            XCTAssertEqual(sceneValue.label, birds ? "小鸟森林" : "兔子草坪")
            XCTAssertEqual(modeValue.label, random ? "随机速度" : "一致速度")
            if recording {
                Thread.sleep(forTimeInterval: hold)
            } else {
                XCTAssertEqual(scene.value as? String, birds ? "1" : "0")
                XCTAssertEqual(randomSpeed.value as? String, random ? "1" : "0")
                let durations = try readDurations(in: app, playing: playing)
                XCTAssertEqual(durations[0], cycle, accuracy: 0.015)
                if random {
                    XCTAssertGreaterThan(Set(durations).count, 1)
                } else {
                    XCTAssertEqual(Set(durations).count, 1)
                }
            }
        }

        if recording {
            XCTContext.runActivity(named: "MEADOW_CAPTURE_BEGIN") { _ in
                print("MEADOW_CAPTURE_BEGIN")
                XCTAssertTrue(sceneValue.waitForExistence(timeout: 7))
            }
        } else {
            checkFormation(in: app, birds: false)
        }
        try observe(birds: false, random: false, playing: false, rate: "1.00", cycle: 1, hold: 2)
        play.tap()
        try observe(birds: false, random: false, playing: true, rate: "1.00", cycle: 1, hold: 2.3)

        scene.tap()
        if !recording { checkFormation(in: app, birds: true) }
        try observe(birds: true, random: false, playing: true, rate: "1.00", cycle: 1, hold: 2.2)

        let plus = stepper.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.5))
        let minus = stepper.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5))
        plus.press(forDuration: 0.25)
        try observe(birds: true, random: false, playing: true, rate: "1.33", cycle: 0.75, hold: 1.8)
        plus.press(forDuration: 0.25)
        try observe(birds: true, random: false, playing: true, rate: "2.00", cycle: 0.50, hold: 2.25)
        minus.press(forDuration: 0.25)
        try observe(birds: true, random: false, playing: true, rate: "1.33", cycle: 0.75, hold: 1.7)
        slider.adjust(toNormalizedSliderPosition: 0)
        try observe(birds: true, random: false, playing: true, rate: "0.57", cycle: 1.75, hold: 4)

        randomSpeed.tap()
        try observe(birds: true, random: true, playing: true, rate: "0.57", cycle: 1.75, hold: 4.5)
        scene.tap()
        try observe(birds: false, random: true, playing: true, rate: "0.57", cycle: 1.75, hold: 3.1)
        randomSpeed.tap()
        try observe(birds: false, random: false, playing: true, rate: "0.57", cycle: 1.75, hold: 1.9)
        play.tap()
        try observe(birds: false, random: false, playing: false, rate: "0.57", cycle: 1.75, hold: 0)
        if recording {
            XCTContext.runActivity(named: "MEADOW_CAPTURE_END") { _ in
                print("MEADOW_CAPTURE_END")
                XCTAssertTrue(play.waitForExistence(timeout: 7))
            }
            // Keep the stopped scene visible until simctl has closed the movie.
            Thread.sleep(forTimeInterval: 3.5)
        }
    }

    private func readDurations(in app: XCUIApplication, playing: Bool) throws -> [Double] {
        try (1...5).map { index in
            let image = app.images["animal\(index)"]
            let value = try XCTUnwrap(image.value as? String, "Missing animation state on animal \(index)")
            let parts = value.split(separator: ":")
            XCTAssertEqual(parts.count, 2, value)
            XCTAssertEqual(parts.first.map(String.init), playing ? "playing" : "stopped", value)
            let duration = try XCTUnwrap(parts.last.flatMap { Double($0) }, value)
            XCTAssertGreaterThan(duration, 0)
            return duration
        }
    }

    private func checkFormation(in app: XCUIApplication, birds: Bool) {
        let f = (1...5).map { app.images["animal\($0)"].frame }
        if birds {
            // The leader flies right, with two companions on each arm of the V.
            XCTAssertGreaterThan(f[0].midX, max(f[1].midX, f[2].midX))
            XCTAssertGreaterThan(min(f[1].midX, f[2].midX), max(f[3].midX, f[4].midX))
            for (upper, lower) in [(3, 1), (1, 0), (0, 2), (2, 4)] {
                XCTAssertLessThan(f[upper].midY, f[lower].midY)
            }
        } else {
            let front = Array(f[0...1])
            let back = Array(f[2...4])
            for near in front {
                for far in back {
                    XCTAssertGreaterThan(near.midY, far.midY)
                    XCTAssertGreaterThan(near.width, far.width)
                }
            }
            XCTAssertLessThan(front[0].midX, front[1].midX)
            XCTAssertLessThan(back[0].midX, back[1].midX)
            XCTAssertLessThan(back[1].midX, back[2].midX)
        }
    }
}
