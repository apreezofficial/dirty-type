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
}
