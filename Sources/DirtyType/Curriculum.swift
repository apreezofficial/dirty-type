import SwiftUI

// MARK: - Models

struct Slide {
    let title: String
    let body: String
    var keys: Set<Character> = []
    var showHands = false
    var tips: [(icon: String, text: String)] = []
}

struct Lesson: Identifiable {
    let id: String
    let title: String
    let blurb: String
    /// Short label of the keys this lesson teaches, e.g. "E I".
    let focus: String
    var slides: [Slide] = []
    var drills: [String] = []
}

struct LearnUnit: Identifiable {
    let id: String
    let number: Int
    let title: String
    let subtitle: String
    let color: Color
    let glyphs: [String]
    let lessons: [Lesson]
}

extension Clay {
    static let lilac = Color(red: 0.72, green: 0.62, blue: 0.96)
    static let mint = Color(red: 0.46, green: 0.86, blue: 0.70)
    static let pink = Color(red: 0.98, green: 0.65, blue: 0.80)
    static let tangerine = Color(red: 1.0, green: 0.68, blue: 0.30)
    static let teal = Color(red: 0.30, green: 0.76, blue: 0.78)
    static let blue = Color(red: 0.38, green: 0.56, blue: 0.96)
}

// MARK: - Curriculum

enum Curriculum {
    static var allLessons: [Lesson] { units.flatMap(\.lessons) }

    static func lesson(id: String) -> Lesson? { allLessons.first { $0.id == id } }

    static func next(after id: String) -> Lesson? {
        let all = allLessons
        guard let index = all.firstIndex(where: { $0.id == id }), index + 1 < all.count else { return nil }
        return all[index + 1]
    }

    static func unit(containing id: String) -> LearnUnit? { units.first { $0.lessons.contains { $0.id == id } } }

    static let units: [LearnUnit] = [
        LearnUnit(id: "u1", number: 1, title: "Hand placement", subtitle: "Where your fingers live", color: Clay.sky, glyphs: ["F", "J"], lessons: [
            Lesson(id: "u1l1", title: "Meet your hands", blurb: "Posture, home position and your ten fingers.", focus: "A S D F", slides: [
                Slide(title: "Sit tall, stay loose", body: "Feet flat, back straight, shoulders relaxed. Let your wrists float just above the keys. Nothing to type yet, just get comfortable.",
                      tips: [("figure.stand", "Feet flat"), ("arrow.up.and.down", "Back straight"), ("hand.raised.fill", "Wrists floating")]),
                Slide(title: "Left hand home", body: "Rest your left fingers on A S D F. Pinky on A, ring on S, middle on D and index on F.", keys: ["a", "s", "d", "f"], showHands: true),
                Slide(title: "Right hand home", body: "Rest your right fingers on J K L ; with the index on J, middle on K, ring on L and pinky on the semicolon.", keys: ["j", "k", "l", ";"], showHands: true),
                Slide(title: "Feel the bumps", body: "F and J have tiny ridges. They are your anchors: find them by touch and you will always know where home is.", keys: ["f", "j"], showHands: true),
                Slide(title: "Thumbs on space", body: "Both thumbs hover over the space bar. Either thumb can press it. All the other fingers stay on home row.", keys: [" "], showHands: true),
                Slide(title: "Always return home", body: "After every key, your finger snaps back to its home spot. That habit is the whole secret. Ready to practise?", keys: ["a", "s", "d", "f", "j", "k", "l", ";"], showHands: true)
            ]),
            Lesson(id: "u1l2", title: "Find the bumps", blurb: "Anchor on F and J until it feels automatic.", focus: "F J",
                   drills: ["ff jj ff jj ff jj", "fj fj jf jf fj fj jf", "fff jjj fjf jfj ffj jjf"]),
            Lesson(id: "u1l3", title: "Thumbs and space", blurb: "Add the space bar with your thumbs.", focus: "space",
                   drills: ["f j f j f j f j", "ff jj ff jj ff jj", "fj jf fj jf fj jf fj"])
        ]),
        LearnUnit(id: "u2", number: 2, title: "Home row", subtitle: "A S D F  J K L ;", color: Clay.lime, glyphs: ["A", "S", "D"], lessons: [
            Lesson(id: "u2l1", title: "Left hand: A S D F", blurb: "Your left four fingers.", focus: "A S D F",
                   drills: ["asdf asdf fdsa fdsa asdf", "as as ad ad af af sa da fa", "sad fad dad ads fads as"]),
            Lesson(id: "u2l2", title: "Right hand: J K L ;", blurb: "Your right four fingers.", focus: "J K L ;",
                   drills: ["jkl; jkl; ;lkj ;lkj jkl;", "jk jk jl jl j; j; kj lj ;j", "all ask lad lass salad flask"]),
            Lesson(id: "u2l3", title: "Reach for G and H", blurb: "Index fingers stretch sideways.", focus: "G H",
                   drills: ["fg fg jh jh fg jh fg jh", "gh hg gh hg gag hag lag", "glad flash shall gash hall dash"]),
            Lesson(id: "u2l4", title: "Home row words", blurb: "Real words from the home row.", focus: "home row",
                   drills: ["a salad; all fall; add a flask", "had a dad; ask a lad; dash and flash", "sad lass shall hash gag; glad flag"])
        ]),
        LearnUnit(id: "u3", number: 3, title: "Top row", subtitle: "Reach up, return home", color: Clay.coral, glyphs: ["E", "R", "T"], lessons: [
            Lesson(id: "u3l1", title: "E and I", blurb: "Middle fingers reach up.", focus: "E I",
                   drills: ["ded ded kik kik eke ide", "led lie sled idle field slide ride", "she hides; see his idle isle"]),
            Lesson(id: "u3l2", title: "R and U", blurb: "Index fingers reach up.", focus: "R U",
                   drills: ["frf frf juj juj rur uru", "rude dirt user rural sulk hurl", "fur lurks; ruler fuels dull drug"]),
            Lesson(id: "u3l3", title: "T and Y", blurb: "Long reach for the index fingers.", focus: "T Y",
                   drills: ["ftf ftf jyj jyj tyt yty", "style fruit yield study duty truly", "the tidy yard; this sty is dusty"]),
            Lesson(id: "u3l4", title: "W and O", blurb: "Ring fingers reach up.", focus: "W O",
                   drills: ["sws sws lol lol wow owl", "word wolf follow towel slow flow", "a wild wolf follows two owls"]),
            Lesson(id: "u3l5", title: "Q and P", blurb: "Pinkies reach the corners.", focus: "Q P",
                   drills: ["aqa aqa ;p; ;p; qp pq", "quiet pulp equip sleepy quirk pop", "a quiet puppy plays; quit the quip"]),
            Lesson(id: "u3l6", title: "Top row mix", blurb: "All of the top row together.", focus: "Q–P",
                   drills: ["your pretty tower topped our wet pot", "we try to type true; ruler, quiet, power", "outer pretty pipe; tropical output"])
        ]),
        LearnUnit(id: "u4", number: 4, title: "Bottom row", subtitle: "Reach down, return home", color: Clay.sun, glyphs: ["V", "B", "N"], lessons: [
            Lesson(id: "u4l1", title: "V and M", blurb: "Index fingers reach down.", focus: "V M",
                   drills: ["fvf fvf jmj jmj vm mv", "move mime vim vivid mud sum", "a vivid mime moves much mud"]),
            Lesson(id: "u4l2", title: "C and comma", blurb: "Middle fingers reach down.", focus: "C ,",
                   drills: ["dcd dcd k,k k,k c, ,c", "cave, come, case, clam, clock,", "cats, cars, cups, cakes, clocks"]),
            Lesson(id: "u4l3", title: "X and period", blurb: "Ring fingers reach down.", focus: "X .",
                   drills: ["sxs sxs l.l l.l x. .x", "exit. fix. tax. next. six. flax.", "the ox fixes six taxes. next exit."]),
            Lesson(id: "u4l4", title: "Z and slash", blurb: "Pinkies reach the bottom corners.", focus: "Z /",
                   drills: ["aza aza ;/; ;/; z/ /z", "zoo zip zeal quiz jazz fizz", "a zebra/zoo; zip/zap; jazz quiz"]),
            Lesson(id: "u4l5", title: "B and N", blurb: "Index fingers stretch inward.", focus: "B N",
                   drills: ["fbf fbf jnj jnj bn nb", "brown bubble nine banana bonnet", "nine brown bananas; bring a bun"]),
            Lesson(id: "u4l6", title: "Whole alphabet", blurb: "Every letter in one go.", focus: "A–Z",
                   drills: ["pack my box with five dozen liquor jugs", "the quick brown fox jumps over the lazy dog", "sphinx of black quartz, judge my vow"])
        ]),
        LearnUnit(id: "u5", number: 5, title: "Numbers", subtitle: "The number row", color: Clay.lilac, glyphs: ["1", "2", "3"], lessons: [
            Lesson(id: "u5l1", title: "1 2 3 4 5", blurb: "Left hand numbers.", focus: "1–5",
                   drills: ["a1a s2s d3d f4f f5f", "12 23 34 45 51 15 24 35", "1 2 3 4 5 5 4 3 2 1 13 24"]),
            Lesson(id: "u5l2", title: "6 7 8 9 0", blurb: "Right hand numbers.", focus: "6–0",
                   drills: ["j6j j7j k8k l9l ;0;", "67 78 89 90 06 09 87 76", "6 7 8 9 0 0 9 8 7 6 68 79"]),
            Lesson(id: "u5l3", title: "Mixed numbers", blurb: "Dates, phone numbers and prices.", focus: "0–9",
                   drills: ["2024 1999 365 100 7 14 21 28", "call 555 0143 or 555 0198", "7 apples, 12 pears, 30 plums, 8 figs"])
        ]),
        LearnUnit(id: "u6", number: 6, title: "Capitals", subtitle: "Shift with the other pinky", color: Clay.pink, glyphs: ["⇧", "A"], lessons: [
            Lesson(id: "u6l1", title: "Shift with pinkies", blurb: "Hold shift with the opposite pinky.", focus: "shift",
                   drills: ["Aa Ss Dd Ff Jj Kk Ll", "Jan Kate Liam Fred Dale Sade", "Hal Gale Kass Dallas Jada"]),
            Lesson(id: "u6l2", title: "Names and places", blurb: "Capital letters in the wild.", focus: "A–Z",
                   drills: ["Lagos Accra Paris Tokyo Quito", "Dad and Ada met Sam in Rome", "Queen Elizabeth visited New York"]),
            Lesson(id: "u6l3", title: "Sentences with capitals", blurb: "Start strong every time.", focus: "shift",
                   drills: ["The sun is up. We are too.", "Mum made Jollof. Ben ate it all.", "Today I will type with care."])
        ]),
        LearnUnit(id: "u7", number: 7, title: "Punctuation", subtitle: "Marks and symbols", color: Clay.mint, glyphs: ["?", "!"], lessons: [
            Lesson(id: "u7l1", title: "Periods and commas", blurb: "The two most common marks.", focus: ". ,",
                   drills: ["Yes, I did. No, I did not.", "Red, blue, green, and gold.", "First, wake up. Next, type. Last, rest."]),
            Lesson(id: "u7l2", title: "Quotes and questions", blurb: "Apostrophes, quotes, ? and !", focus: "' \" ? !",
                   drills: ["It's fine. Don't worry. We'll go.", "\"Why?\" she asked. \"Because!\" he said.", "Really? Yes! Wow, what a day!"]),
            Lesson(id: "u7l3", title: "Symbols", blurb: "Brackets, dashes and more.", focus: "( ) - & %",
                   drills: ["(ok) (yes) (no) - ok - yes - no", "Tom & Jo scored 90% on the quiz.", "Use #tags, @names, and $prices."])
        ]),
        LearnUnit(id: "u8", number: 8, title: "Common words", subtitle: "The words you type most", color: Clay.tangerine, glyphs: ["the", "and"], lessons: [
            Lesson(id: "u8l1", title: "First 20 words", blurb: "Short words, fast fingers.", focus: "words",
                   drills: ["the of and to in is you that it he", "was for on are as with his they at be", "this from I have or by one had not but"]),
            Lesson(id: "u8l2", title: "Next 20 words", blurb: "A little longer.", focus: "words",
                   drills: ["what all were we when your can said there use", "an each which she do how their if will up", "other about out many then them these so some her"]),
            Lesson(id: "u8l3", title: "Everyday words", blurb: "Words from daily life.", focus: "words",
                   drills: ["water people time first work day make number", "world house family friend morning evening", "kitchen window garden market school music"])
        ]),
        LearnUnit(id: "u9", number: 9, title: "Sentences", subtitle: "Flow from word to word", color: Clay.teal, glyphs: ["Aa", "."], lessons: [
            Lesson(id: "u9l1", title: "Short sentences", blurb: "Small and steady.", focus: "flow",
                   drills: ["The cat sat on the warm mat.", "We walk to school each morning.", "Rain fell softly on the quiet town."]),
            Lesson(id: "u9l2", title: "Proverbs", blurb: "Old sayings, new rhythm.", focus: "flow",
                   drills: ["A journey of a thousand miles begins with a single step.", "Practice makes progress, not perfection.", "Slow and steady wins the race."]),
            Lesson(id: "u9l3", title: "Little stories", blurb: "A few lines at a time.", focus: "flow",
                   drills: ["Ada found a tiny seed. She planted it, watered it, and waited.", "One morning a green shoot pushed up through the soil.", "Ada smiled. Patience, she learned, always grows something."])
        ]),
        LearnUnit(id: "u10", number: 10, title: "Speed building", subtitle: "Push your pace", color: Clay.blue, glyphs: ["⚡"], lessons: [
            Lesson(id: "u10l1", title: "Warm-up sprint", blurb: "Stay accurate while you speed up.", focus: "speed",
                   drills: ["quick brown foxes jump over lazy dogs near the river bank", "bright ideas take shape when your hands know the way", "small steps make a steady rhythm and steady rhythm becomes speed"]),
            Lesson(id: "u10l2", title: "Rhythm run", blurb: "Even beats, even keystrokes.", focus: "speed",
                   drills: ["we type with a calm and even beat, one key then the next, never rushing, never stalling", "good speed is just good rhythm repeated again and again until it feels like breathing"]),
            Lesson(id: "u10l3", title: "Marathon", blurb: "A long passage. Breathe and flow.", focus: "speed",
                   drills: ["The best typists are not the ones who hit keys the hardest. They keep their hands light, their eyes ahead of their fingers, and their minds calm. Mistakes happen, and they simply fix them and move on."])
        ])
    ]
}

// MARK: - Progress

@MainActor
final class LearnProgress: ObservableObject {
    @Published private(set) var stars: [String: Int]
    private let storageKey = "lessonStars"

    init() {
        stars = (UserDefaults.standard.dictionary(forKey: "lessonStars") as? [String: Int]) ?? [:]
    }

    func record(_ id: String, stars earned: Int) {
        stars[id] = max(stars[id] ?? 0, earned)
        UserDefaults.standard.set(stars, forKey: storageKey)
    }

    func reset() {
        stars = [:]
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    func isDone(_ id: String) -> Bool { (stars[id] ?? 0) > 0 }
    func stars(for id: String) -> Int { stars[id] ?? 0 }
    var totalStars: Int { stars.values.reduce(0, +) }
    var maxStars: Int { Curriculum.allLessons.count * 3 }
    var completed: Int { Curriculum.allLessons.filter { isDone($0.id) }.count }
    var total: Int { Curriculum.allLessons.count }
    var nextLesson: Lesson? { Curriculum.allLessons.first { !isDone($0.id) } }
    var upcomingTitles: [String] { Curriculum.allLessons.filter { !isDone($0.id) }.prefix(3).map(\.title) }
    func completed(in unit: LearnUnit) -> Int { unit.lessons.filter { isDone($0.id) }.count }
    func unitsDone() -> Int { Curriculum.units.filter { completed(in: $0) == $0.lessons.count }.count }
}
