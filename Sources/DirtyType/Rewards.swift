import SwiftUI

struct Sticker: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let color: Color
    let hint: String
}

/// Daily streak, collectible stickers and game stats. Everything is stored on this Mac only.
@MainActor
final class Rewards: ObservableObject {
    @Published private(set) var streak: Int
    @Published private(set) var bestStreak: Int
    @Published private(set) var owned: Set<String>
    @Published private(set) var rainBest: Int
    @Published private(set) var rainLast: Int
    @Published private(set) var rainPlays: Int
    @Published private(set) var runnerBest: Int
    @Published private(set) var runnerLast: Int
    @Published private(set) var runnerPlays: Int
    @Published private(set) var speedBest: Int
    @Published private(set) var speedRuns: Int
    @Published private(set) var ghostWins: Int
    @Published private(set) var goalHits: Int
    @Published private(set) var lastGame: String
    @Published private(set) var lastScore: Int
    /// The sticker that was just earned; the toast shows it, then clears it.
    @Published var justEarned: Sticker?

    private let defaults = UserDefaults.standard
    private var lastDay: String

    static let stickers: [Sticker] = [
        Sticker(id: "first-steps", title: "First Steps", symbol: "shoeprints.fill", color: Clay.lime, hint: "Finish your first lesson"),
        Sticker(id: "star-catcher", title: "Candy Catcher", symbol: "candy", color: Clay.coral, hint: "Earn 3 candies on a lesson"),
        Sticker(id: "five-lessons", title: "High Five", symbol: "hand.raised.fill", color: Clay.coral, hint: "Finish 5 lessons"),
        Sticker(id: "unit-hero", title: "Unit Hero", symbol: "flag.fill", color: Clay.sky, hint: "Finish a whole unit"),
        Sticker(id: "ten-stars", title: "Sparkler", symbol: "sparkles", color: Clay.lilac, hint: "Collect 10 candies"),
        Sticker(id: "fifty-stars", title: "Candy Crown", symbol: "crown.fill", color: Clay.tangerine, hint: "Collect 50 candies"),
        Sticker(id: "hot-streak", title: "Hot Streak", symbol: "flame.fill", color: Clay.coral, hint: "Practice 3 days in a row"),
        Sticker(id: "week-warrior", title: "Week Warrior", symbol: "bolt.fill", color: Clay.sun, hint: "Practice 7 days in a row"),
        Sticker(id: "rain-maker", title: "Rain Maker", symbol: "cloud.rain.fill", color: Clay.sky, hint: "Play Word Rain"),
        Sticker(id: "rain-master", title: "Storm Chaser", symbol: "trophy.fill", color: Clay.mint, hint: "Score 150 in Word Rain"),
        Sticker(id: "runner", title: "Speedy Lamb", symbol: "figure.run", color: Clay.lime, hint: "Play Key Runner"),
        Sticker(id: "runner-master", title: "Hurdle Hero", symbol: "medal.fill", color: Clay.sun, hint: "Score 250 in Key Runner"),
        Sticker(id: "speed-starter", title: "Speed Starter", symbol: "stopwatch.fill", color: Clay.sky, hint: "Finish a speed test"),
        Sticker(id: "ghost-buster", title: "Ghost Buster", symbol: "hare.fill", color: Clay.lilac, hint: "Beat the ghost"),
        Sticker(id: "goal-getter", title: "Goal Getter", symbol: "target", color: Clay.coral, hint: "Reach your WPM goal"),
        Sticker(id: "graduate", title: "Typing Champ", symbol: "graduationcap.fill", color: Clay.pink, hint: "Finish every lesson"),
    ]

    init() {
        let d = UserDefaults.standard
        lastDay = d.string(forKey: "streakLast") ?? ""
        let saved = d.integer(forKey: "streakCount")
        // A streak is only alive if the last practice day was today or yesterday.
        streak = Rewards.isAlive(last: d.string(forKey: "streakLast") ?? "") ? saved : 0
        bestStreak = d.integer(forKey: "bestStreak")
        owned = Set(d.stringArray(forKey: "stickers") ?? [])
        rainBest = d.integer(forKey: "rainBest")
        rainLast = d.integer(forKey: "rainLast")
        rainPlays = d.integer(forKey: "rainPlays")
        runnerBest = d.integer(forKey: "runnerBest")
        runnerLast = d.integer(forKey: "runnerLast")
        runnerPlays = d.integer(forKey: "runnerPlays")
        speedBest = d.integer(forKey: "speedBest")
        speedRuns = d.integer(forKey: "speedRuns")
        ghostWins = d.integer(forKey: "ghostWins")
        goalHits = d.integer(forKey: "goalHits")
        lastGame = d.string(forKey: "lastGame") ?? ""
        lastScore = d.integer(forKey: "lastScore")
    }

    private static func key(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    private static func isAlive(last: String) -> Bool {
        guard !last.isEmpty else { return false }
        let now = Date()
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now
        return last == key(now) || last == key(yesterday)
    }

    /// Call whenever the child finishes a lesson or a game.
    func practiced() {
        let today = Self.key(Date())
        guard lastDay != today else { return }
        let yesterday = Self.key(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
        streak = (lastDay == yesterday) ? streak + 1 : 1
        lastDay = today
        bestStreak = max(bestStreak, streak)
        defaults.set(today, forKey: "streakLast")
        defaults.set(streak, forKey: "streakCount")
        defaults.set(bestStreak, forKey: "bestStreak")
    }

    func finishedRain(score: Int) {
        rainLast = score
        rainPlays += 1
        rainBest = max(rainBest, score)
        defaults.set(rainLast, forKey: "rainLast")
        defaults.set(rainPlays, forKey: "rainPlays")
        defaults.set(rainBest, forKey: "rainBest")
        remember(game: "Word Rain", score: score)
        practiced()
    }

    func finishedRunner(score: Int) {
        runnerLast = score
        runnerPlays += 1
        runnerBest = max(runnerBest, score)
        defaults.set(runnerLast, forKey: "runnerLast")
        defaults.set(runnerPlays, forKey: "runnerPlays")
        defaults.set(runnerBest, forKey: "runnerBest")
        remember(game: "Key Runner", score: score)
        practiced()
    }

    func finishedSpeed(wpm: Int, beatGhost: Bool, hitGoal: Bool) {
        speedRuns += 1
        speedBest = max(speedBest, wpm)
        if beatGhost { ghostWins += 1 }
        if hitGoal { goalHits += 1 }
        defaults.set(speedRuns, forKey: "speedRuns")
        defaults.set(speedBest, forKey: "speedBest")
        defaults.set(ghostWins, forKey: "ghostWins")
        defaults.set(goalHits, forKey: "goalHits")
        practiced()
    }

    /// Best score and play count for games added later (Candy Jar, Spear Duel). Stored per game id.
    func recordGame(_ id: String, score: Int, title: String) {
        let best = max(defaults.integer(forKey: id + "Best"), score)
        defaults.set(best, forKey: id + "Best")
        defaults.set(defaults.integer(forKey: id + "Plays") + 1, forKey: id + "Plays")
        remember(game: title, score: score)
        practiced()
    }

    func bestScore(_ id: String) -> Int { defaults.integer(forKey: id + "Best") }

    private func remember(game: String, score: Int) {
        lastGame = game; lastScore = score
        defaults.set(game, forKey: "lastGame")
        defaults.set(score, forKey: "lastScore")
    }

    /// Unlock any sticker whose condition is now true. Plays a sound and shows a toast for the first new one.
    func evaluate(progress: LearnProgress) {
        var earned: [String] = []
        if progress.completed >= 1 { earned.append("first-steps") }
        if progress.stars.values.contains(3) { earned.append("star-catcher") }
        if progress.completed >= 5 { earned.append("five-lessons") }
        if progress.unitsDone() >= 1 { earned.append("unit-hero") }
        if progress.totalStars >= 10 { earned.append("ten-stars") }
        if progress.totalStars >= 50 { earned.append("fifty-stars") }
        if bestStreak >= 3 { earned.append("hot-streak") }
        if bestStreak >= 7 { earned.append("week-warrior") }
        if rainPlays >= 1 { earned.append("rain-maker") }
        if rainBest >= 150 { earned.append("rain-master") }
        if runnerPlays >= 1 { earned.append("runner") }
        if speedRuns >= 1 { earned.append("speed-starter") }
        if ghostWins >= 1 { earned.append("ghost-buster") }
        if goalHits >= 1 { earned.append("goal-getter") }
        if runnerBest >= 250 { earned.append("runner-master") }
        if progress.completed == progress.total && progress.total > 0 { earned.append("graduate") }

        let fresh = earned.filter { !owned.contains($0) }
        guard !fresh.isEmpty else { return }
        owned.formUnion(fresh)
        defaults.set(Array(owned), forKey: "stickers")
        if let first = Self.stickers.first(where: { fresh.contains($0.id) }) {
            SoundFX.shared.play(.sticker)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) { justEarned = first }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(3.2))
                withAnimation(.easeIn(duration: 0.3)) { if self.justEarned?.id == first.id { self.justEarned = nil } }
            }
        }
    }

    func reset() {
        streak = 0; bestStreak = 0; owned = []; rainBest = 0; rainLast = 0; rainPlays = 0; lastDay = ""
        runnerBest = 0; runnerLast = 0; runnerPlays = 0; lastGame = ""; lastScore = 0
        speedBest = 0; speedRuns = 0; ghostWins = 0; goalHits = 0
        for key in ["streakLast", "streakCount", "bestStreak", "stickers", "rainBest", "rainLast", "rainPlays",
                    "runnerBest", "runnerLast", "runnerPlays", "lastGame", "lastScore",
                    "speedBest", "speedRuns", "ghostWins", "goalHits",
                    "jarBest", "jarPlays", "duelBest", "duelPlays"] {
            defaults.removeObject(forKey: key)
        }
    }
}

/// The pop-up shown when a new sticker is earned.
struct StickerToast: View {
    let sticker: Sticker
    var body: some View {
        HStack(spacing: 14) {
            StickerBadge(sticker: sticker, owned: true, size: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text("NEW STICKER!").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(2).opacity(0.6)
                Text(sticker.title).font(.display(24))
            }
            .foregroundStyle(Clay.ink)
        }
        .padding(.horizontal, 20).padding(.vertical, 14)
        .background(Capsule().fill(Clay.cream).shadow(color: .black.opacity(0.25), radius: 14, y: 8))
        .overlay(Capsule().stroke(sticker.color, lineWidth: 3))
        .overlay(alignment: .leading) { CandyBurst(count: 14, radius: 110, life: 1.2).offset(x: 30) }
    }
}

struct StickerBadge: View {
    let sticker: Sticker
    let owned: Bool
    var size: CGFloat = 76
    var body: some View {
        ZStack {
            Circle().fill(owned ? AnyShapeStyle(sticker.color) : AnyShapeStyle(Clay.ink.opacity(0.1)))
                .shadow(color: owned ? sticker.color.opacity(0.5) : .clear, radius: 0, y: size * 0.06)
            Circle().stroke(.white.opacity(owned ? 0.7 : 0.2), lineWidth: size * 0.05).padding(size * 0.06)
            if owned && sticker.symbol == "candy" {
                Candy(color: .white, size: size * 0.34)
            } else {
                Image(systemName: owned ? sticker.symbol : "lock.fill")
                    .font(.system(size: size * 0.42, weight: .bold))
                    .foregroundStyle(owned ? .white : Clay.ink.opacity(0.3))
            }
        }
        .frame(width: size, height: size)
    }
}

/// Flame pill that shows the daily streak.
struct StreakPill: View {
    @EnvironmentObject private var rewards: Rewards
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "flame.fill").foregroundStyle(rewards.streak > 0 ? Clay.coral : Clay.ink.opacity(0.35))
            Text(rewards.streak == 1 ? "1 day" : "\(rewards.streak) days")
                .font(.system(size: 15, weight: .bold, design: .rounded))
        }
        .padding(.horizontal, 14).padding(.vertical, 9)
        .background(.white.opacity(0.92), in: Capsule())
        .foregroundStyle(Clay.ink)
        .help("Your practice streak")
    }
}
