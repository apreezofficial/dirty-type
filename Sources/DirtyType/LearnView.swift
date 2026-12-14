import SwiftUI

struct LearnView: View {
    let name: String
    let onBack: () -> Void
    let onOpen: (Lesson) -> Void
    @EnvironmentObject private var progress: LearnProgress
    @State private var openUnit: LearnUnit?
    @State private var picked: Lesson?
    @State private var angle: Double = 0
    @State private var spinning = false

    private static let wheelLessons: [Lesson] = ["u3l1", "u3l2", "u3l3", "u3l4", "u3l5", "u4l1", "u4l2", "u4l5"].compactMap { Curriculum.lesson(id: $0) }

    var body: some View {
        GeometryReader { geo in
            let sheetHeight = max(430, geo.size.height - 292)
            ZStack(alignment: .bottom) {
                ClayBackdrop(showProps: false)
                VStack(spacing: 18) {
                    header
                    statsCard
                    Spacer()
                }
                sheet.frame(height: sheetHeight)
                if let unit = openUnit { unitDetail(unit) }
                if let lesson = picked { pickedOverlay(lesson) }
            }
        }
    }

    // MARK: Header and stats

    private var header: some View {
        HStack {
            Button(action: onBack) {
                Text("← Home").font(.system(size: 15, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 18).padding(.vertical, 9)
                    .background(.white.opacity(0.92), in: Capsule()).foregroundStyle(Clay.ink)
            }.buttonStyle(ClayPress())
            Spacer()
            Text("Learn").font(.display(30)).foregroundStyle(.white).softGlow()
            Spacer()
            LogoMark(width: 44)
        }
        .padding(.horizontal, 36).padding(.top, 20)
    }

    private var statsCard: some View {
        HStack(spacing: 22) {
            ZStack {
                Circle().fill(Clay.lime.opacity(0.95)).shadow(color: Clay.lime.tinted(-0.45), radius: 0, y: 5)
                WoollyMascot(size: 92)
            }
            .frame(width: 108, height: 108)
            VStack(alignment: .leading, spacing: 6) {
                Text("You are doing great, \(name)!").font(.display(28)).tracking(-0.5)
                Text("You have earned \(progress.totalStars) of \(progress.maxStars) candies").font(.system(size: 16, design: .rounded)).opacity(0.9)
                if let next = progress.nextLesson {
                    Text("Next up: \(next.title)  ·  win up to 3 candies").font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundStyle(Clay.lime)
                } else {
                    Text("Every lesson complete. Legend.").font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundStyle(Clay.lime)
                }
            }
            Spacer(minLength: 12)
            HStack(spacing: 12) {
                statBubble("candy", progress.totalStars, Clay.coral)
                statBubble("checkmark.circle.fill", progress.completed, Clay.mint)
                statBubble("trophy.fill", progress.unitsDone(), Clay.coral)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24).padding(.vertical, 18)
        .background(RoundedRectangle(cornerRadius: 34, style: .continuous).fill(Color(red: 0.03, green: 0.25, blue: 0.16).opacity(0.8)))
        .overlay(RoundedRectangle(cornerRadius: 34, style: .continuous).stroke(.white.opacity(0.25), lineWidth: 1.5))
        .padding(.horizontal, 40)
    }

    private func statBubble(_ icon: String, _ value: Int, _ color: Color) -> some View {
        VStack(spacing: 6) {
            if icon == "candy" { WobblyCandy(color: color, size: 18).frame(height: 24) }
            else { Image(systemName: icon).font(.system(size: 20, weight: .bold)).foregroundStyle(color) }
            Text("\(value)").font(.system(size: 18, weight: .bold, design: .rounded)).monospacedDigit()
        }
        .frame(width: 58, height: 82)
        .background(Capsule().fill(.white.opacity(0.14)))
    }

    // MARK: Sheet

    private var sheet: some View {
        UnevenRoundedRectangle(topLeadingRadius: 46, topTrailingRadius: 46)
            .fill(Clay.cream)
            .shadow(color: .black.opacity(0.18), radius: 24, x: 0, y: -6)
            .overlay {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        HStack(alignment: .top, spacing: 22) {
                            continueCard
                            spinCard.frame(width: 340)
                        }
                        Text("UNITS").font(.system(size: 13, weight: .bold, design: .monospaced)).tracking(2.5).foregroundStyle(Clay.ink.opacity(0.7))
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: 20)], spacing: 22) {
                            ForEach(Curriculum.units) { unit in
                                UnitTile(unit: unit, done: progress.completed(in: unit)) { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { openUnit = unit } }
                            }
                        }
                    }
                    .padding(.horizontal, 36).padding(.top, 30).padding(.bottom, 40)
                }
            }
            .padding(.horizontal, 28)
    }

    private var continueCard: some View {
        let next = progress.nextLesson
        return Button { if let next { onOpen(next) } } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text(next == nil ? "ALL DONE" : "CONTINUE").font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(2)
                Text(next?.title ?? "You finished the track!").font(.display(32)).tracking(-0.5)
                Text(next.map { "\(Curriculum.unit(containing: $0.id)?.title ?? "")  ·  \($0.blurb)" } ?? "Replay any lesson to chase three candies.")
                    .font(.system(size: 15, design: .rounded)).opacity(0.8)
                Spacer(minLength: 0)
                if next != nil {
                    Text("Start  →").font(.system(size: 16, weight: .bold, design: .rounded))
                        .padding(.horizontal, 22).padding(.vertical, 10).background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                }
            }
            .foregroundStyle(Clay.ink)
            .padding(24).frame(maxWidth: .infinity, minHeight: 178, maxHeight: 178, alignment: .topLeading)
            .clay(Clay.lime)
            .contentShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        }
        .buttonStyle(ClayPress())
    }

    private var spinCard: some View {
        ZStack(alignment: .leading) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Spin to Learn").font(.display(26)).tracking(-0.5)
                Text("Let Woolly pick a key to practise.").font(.system(size: 14, design: .rounded)).opacity(0.8).frame(width: 150, alignment: .leading)
                Spacer(minLength: 0)
                Button(action: spin) {
                    Text(spinning ? "Spinning…" : "Spin now  ›").font(.system(size: 15, weight: .bold, design: .rounded))
                        .padding(.horizontal, 18).padding(.vertical, 9).background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                }
                .buttonStyle(ClayPress()).disabled(spinning)
            }
            .foregroundStyle(Clay.ink)
            .padding(22)
            SpinWheel(lessons: Self.wheelLessons, angle: angle)
                .frame(width: 200, height: 200)
                .offset(x: 150, y: 70)
        }
        .frame(maxWidth: .infinity, minHeight: 178, maxHeight: 178, alignment: .leading)
        .clay(Clay.lilac)
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
    }

    private func spin() {
        guard !spinning else { return }
        spinning = true
        let count = Self.wheelLessons.count
        let sweep = 360.0 / Double(count)
        let k = Int.random(in: 0..<count)
        let base = (angle / 360).rounded(.down) * 360
        let target = base + 360 * 5 + (360 - (Double(k) + 0.5) * sweep)
        withAnimation(.timingCurve(0.15, 0.75, 0.12, 1, duration: 4.0)) { angle = target }
        SoundFX.shared.play(.whoosh)
        Task { @MainActor in
            // wheel ticks that slow down as the wheel does
            let ticks = 34
            var last = 0.0
            for i in 1...ticks {
                let at = 4.0 * (1 - pow(1 - Double(i) / Double(ticks), 1.0 / 2.6))
                try? await Task.sleep(for: .seconds(max(0.005, at - last)))
                last = at
                SoundFX.shared.play(.tick, volume: 0.7)
            }
            try? await Task.sleep(for: .seconds(max(0.1, 4.2 - last)))
            SoundFX.shared.play(.levelUp)
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { picked = Self.wheelLessons[k] }
            spinning = false
        }
    }

    // MARK: Overlays

    private func unitDetail(_ unit: LearnUnit) -> some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { withAnimation { openUnit = nil } }
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous).fill(unit.color).frame(width: 56, height: 56)
                        Text(unit.glyphs.first ?? "").font(.display(24)).foregroundStyle(Clay.ink)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("UNIT \(unit.number)").font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(2).opacity(0.6)
                        Text(unit.title).font(.display(30))
                    }
                    Spacer()
                    Button { withAnimation { openUnit = nil } } label: {
                        Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).frame(width: 38, height: 38)
                            .background(Clay.ink.opacity(0.1), in: Circle())
                    }.buttonStyle(ClayPress())
                }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        ForEach(Array(unit.lessons.enumerated()), id: \.element.id) { index, lesson in
                            lessonRow(index + 1, lesson, color: unit.color)
                        }
                    }
                }
            }
            .foregroundStyle(Clay.ink)
            .padding(28)
            .frame(width: 560).frame(maxHeight: 560)
            .background(RoundedRectangle(cornerRadius: 36, style: .continuous).fill(Clay.cream).shadow(color: .black.opacity(0.3), radius: 30, y: 16))
            .transition(.scale(scale: 0.92).combined(with: .opacity))
        }
        .transition(.opacity)
    }

    private func lessonRow(_ number: Int, _ lesson: Lesson, color: Color) -> some View {
        let stars = progress.stars(for: lesson.id)
        let isNext = progress.nextLesson?.id == lesson.id
        return Button {
            withAnimation { openUnit = nil }
            onOpen(lesson)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(stars > 0 ? Clay.mint : color.opacity(0.55)).frame(width: 42, height: 42)
                    if stars > 0 { Image(systemName: "checkmark").font(.system(size: 16, weight: .heavy)) }
                    else { Text("\(number)").font(.system(size: 16, weight: .bold, design: .rounded)) }
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(lesson.title).font(.system(size: 17, weight: .bold, design: .rounded))
                        if isNext {
                            Text("NEXT UP").font(.system(size: 10, weight: .heavy, design: .monospaced))
                                .padding(.horizontal, 7).padding(.vertical, 3).background(Clay.lime, in: Capsule())
                        }
                    }
                    Text(lesson.blurb).font(.system(size: 13, design: .rounded)).opacity(0.65)
                }
                Spacer()
                HStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { i in
                        Candy(color: CandyPalette.colors[i % 3], size: 11, earned: i < stars)
                    }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white.opacity(0.85)))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(isNext ? Clay.lime : .clear, lineWidth: 3))
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(ClayPress())
    }

    private func pickedOverlay(_ lesson: Lesson) -> some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { withAnimation { picked = nil } }
            VStack(spacing: 14) {
                WoollyMascot(size: 120, talking: true)
                Text("Woolly picked").font(.system(size: 14, weight: .bold, design: .monospaced)).tracking(2).opacity(0.6)
                Text(lesson.focus).font(.display(64)).tracking(-1)
                Text(lesson.title).font(.system(size: 18, weight: .semibold, design: .rounded))
                HStack(spacing: 12) {
                    Button { withAnimation { picked = nil } } label: {
                        Text("Close").font(.system(size: 15, weight: .bold, design: .rounded))
                            .padding(.horizontal, 22).padding(.vertical, 11).background(Clay.ink.opacity(0.1), in: Capsule())
                    }.buttonStyle(ClayPress())
                    Button { withAnimation { picked = nil }; onOpen(lesson) } label: {
                        Text("Practise it  →").font(.system(size: 16, weight: .bold, design: .rounded))
                            .padding(.horizontal, 26).padding(.vertical, 12).background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                    }.buttonStyle(ClayPress()).keyboardShortcut(.defaultAction)
                }
            }
            .foregroundStyle(Clay.ink)
            .padding(32).frame(width: 420)
            .background(RoundedRectangle(cornerRadius: 36, style: .continuous).fill(Clay.cream).shadow(color: .black.opacity(0.3), radius: 30, y: 16))
            .transition(.scale(scale: 0.9).combined(with: .opacity))
        }
        .transition(.opacity)
    }
}

// MARK: - Unit tile

struct UnitTile: View {
    let unit: LearnUnit
    let done: Int
    let action: () -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top) {
                    Text("UNIT \(unit.number)").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(1.8).opacity(0.6)
                    Spacer()
                    glyphs
                }
                Text(unit.title).font(.display(25)).tracking(-0.5).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Text(unit.subtitle).font(.system(size: 13, design: .rounded)).opacity(0.75).lineLimit(1)
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    Capsule().fill(Clay.ink.opacity(0.15)).frame(height: 8)
                        .overlay(alignment: .leading) {
                            GeometryReader { geo in
                                Capsule().fill(Clay.ink).frame(width: geo.size.width * CGFloat(done) / CGFloat(max(unit.lessons.count, 1)))
                            }
                        }
                    Text("\(done)/\(unit.lessons.count)").font(.system(size: 12, weight: .bold, design: .monospaced))
                }
            }
            .foregroundStyle(Clay.ink)
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 176, maxHeight: 176, alignment: .topLeading)
            .clay(unit.color, radius: 28)
            .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .buttonStyle(ClayPress())
        .onHover { hovered = $0 }
        .offset(y: hovered ? -6 : 0)
        .animation(.spring(response: 0.3, dampingFraction: 0.65), value: hovered)
    }

    private var glyphs: some View {
        HStack(spacing: -8) {
            ForEach(Array(unit.glyphs.prefix(3).enumerated()), id: \.offset) { index, glyph in
                ClayKey(letter: glyph, color: .white.opacity(0.92), size: 38)
                    .rotationEffect(.degrees([-9, 6, -4][index % 3]))
                    .offset(y: CGFloat(index % 2) * 8)
            }
        }
    }
}

// MARK: - Spin wheel

struct SpinWheel: View {
    let lessons: [Lesson]
    let angle: Double

    private let palette: [Color] = [Clay.lime, Color(red: 1, green: 0.97, blue: 0.88), Clay.sun]

    var body: some View {
        let count = lessons.count
        let sweep = 360.0 / Double(count)
        ZStack {
            Circle().fill(Color(red: 1, green: 0.97, blue: 0.88)).padding(-8).shadow(color: .black.opacity(0.2), radius: 10, y: 8)
            ZStack {
                ForEach(0..<count, id: \.self) { i in
                    WedgeShape(start: Double(i) * sweep - 90, end: Double(i + 1) * sweep - 90)
                        .fill(palette[i % palette.count])
                    Text(lessons[i].focus).font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundStyle(Clay.ink)
                        .frame(width: 60).offset(x: 58)
                        .rotationEffect(.degrees((Double(i) + 0.5) * sweep - 90))
                }
            }
            .rotationEffect(.degrees(angle))
            Circle().fill(Clay.tangerine).frame(width: 40, height: 40).overlay(Circle().stroke(.white, lineWidth: 4))
                .overlay(Image(systemName: "arrow.2.circlepath").font(.system(size: 14, weight: .bold)).foregroundStyle(.white))
            Triangle().fill(Clay.coral).frame(width: 28, height: 30).offset(y: -88)
                .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
        }
        .clipShape(Rectangle())
    }
}

struct WedgeShape: Shape {
    let start: Double
    let end: Double
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        p.move(to: c)
        p.addArc(center: c, radius: rect.width / 2, startAngle: .degrees(start), endAngle: .degrees(end), clockwise: false)
        p.closeSubpath()
        return p
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
