import XCTest
@testable import DirtyType

@MainActor
final class KeymapTests: XCTestCase {
    func testLowercaseLettersMapToThemselves() {
        XCTAssertEqual(Keymap.info("f")?.key, "f")
        XCTAssertEqual(Keymap.info("f")?.shift, false)
    }

    func testUppercaseNeedsShift() {
        XCTAssertEqual(Keymap.info("H")?.key, "h")
        XCTAssertEqual(Keymap.info("H")?.shift, true)
    }

    func testShiftedSymbolsMapToBaseKey() {
        XCTAssertEqual(Keymap.info("!")?.key, "1")
        XCTAssertEqual(Keymap.info("!")?.shift, true)
    }

    func testUnknownCharacterHasNoKey() {
        XCTAssertNil(Keymap.info("€"))
    }

    func testHomeRowLettersUseTheIndexFingers() {
        XCTAssertEqual(Keymap.fingerOf["f"], .li)
        XCTAssertEqual(Keymap.fingerOf["j"], .ri)
    }

    func testShiftAddsTheOppositePinky() {
        // "H" is typed with the right index plus the left pinky on Shift
        XCTAssertTrue(Keymap.fingers(for: "H").contains(.lp))
    }
}

@MainActor
final class CurriculumTests: XCTestCase {
    func testThereAreTenUnits() {
        XCTAssertEqual(Curriculum.units.count, 10)
    }

    func testEveryLessonHasSomethingToDo() {
        // some lessons are slides, some are drills, some are both
        for lesson in Curriculum.allLessons {
            XCTAssertFalse(lesson.slides.isEmpty && lesson.drills.isEmpty, "\(lesson.id) is empty")
        }
    }

    func testLessonIdsAreUnique() {
        let ids = Curriculum.allLessons.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count)
    }

    func testNextLessonFollowsTheOrder() throws {
        let first = try XCTUnwrap(Curriculum.allLessons.first)
        let second = try XCTUnwrap(Curriculum.allLessons.dropFirst().first)
        XCTAssertEqual(Curriculum.next(after: first.id)?.id, second.id)
    }

    // MARK: Onboarding and the newer games

    func testCandyPopFinishesInAnyOrderAndForgivesWrongKeys() {
        var game = CandyPop()
        XCTAssertFalse(game.press("z"))
        for key in "YdnAc" { XCTAssertTrue(game.press(key)) }
        XCTAssertFalse(game.press("c"), "already popped")
        XCTAssertTrue(game.done)
        XCTAssertNil(game.next)
    }

    func testEverySpeedPalSavesAnAnswerProfileKnows() {
        for pal in SpeedPal.all {
            XCTAssertGreaterThan(pal.goal, 0)
            XCTAssertTrue(Answers.experiences.contains(pal.experience))
        }
    }

    @MainActor func testPausedGamesHoldStillAndCarryOnAfterwards() {
        let duel = DuelGame()
        duel.start(); duel.paused = true; duel.step(1)
        XCTAssertEqual(duel.goat, 0)
        duel.paused = false; duel.step(1)
        XCTAssertGreaterThan(duel.goat, 0)

        let jar = JarGame()
        jar.start(); jar.paused = true; jar.step(1)
        XCTAssertTrue(jar.drops.isEmpty)
        jar.start()
        XCTAssertFalse(jar.paused, "a new round never starts frozen")
        jar.step(2)
        XCTAssertFalse(jar.drops.isEmpty)
    }

    @MainActor func testDuelIsWonByEightWordsAndSlowTypistsGetTime() {
        XCTAssertGreaterThan(DuelGame.goatSeconds(wpm: GamePace.wpm(goal: 10)), 60)
        let duel = DuelGame()
        duel.start()
        for _ in 0..<DuelGame.wordsToWin { XCTAssertEqual(duel.phase, .playing); duel.input(duel.word) }
        XCTAssertEqual(duel.phase, .won)
    }
}
