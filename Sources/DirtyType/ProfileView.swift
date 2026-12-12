import SwiftUI

/// Answer choices, shared by onboarding and the profile editor.
enum Answers {
    static let purposes = ["To type super fast", "To play typing games", "To beat my friends", "To get ready for school", "Just for fun"]
    static let experiences = ["One finger, hunting for keys", "A few fingers, peeking at the keys", "Most fingers, sometimes peeking", "All ten, eyes up!"]
    static let minutes = [5, 10, 15, 20]
    static let hardest = ["Oops, too many typos", "Going fast", "Reaching the far-away keys", "Numbers and symbols"]
}

struct ProfileView: View {
    let layout: String
    let onBack: () -> Void
    let onEraseAll: () -> Void
    @EnvironmentObject private var progress: LearnProgress
    @EnvironmentObject private var rewards: Rewards
    @AppStorage("firstName") private var name = ""
    @AppStorage("goalWPM") private var goal = 0
    @AppStorage("purpose") private var purpose = ""
    @AppStorage("experience") private var experience = ""
    @AppStorage("dailyMinutes") private var dailyMinutes = 10
    @AppStorage("hardest") private var hardest = ""
    @AppStorage("textScale") private var textScale = 1.25
    @AppStorage("voiceName") private var voiceName = ""
    @State private var editingName = false
    @State private var draftName = ""
    @State private var confirm: Confirm?
    @State private var toast: String?
    @FocusState private var nameFocused: Bool

    enum Confirm { case progress, everything }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                ClayBackdrop(showProps: false)
                VStack(spacing: 18) {
                    header
                    identityCard
                    Spacer()
                }
                sheet.frame(height: max(430, geo.size.height - 262))
                if let confirm { confirmDialog(confirm) }
                if let toast {
                    Text(toast).font(.system(size: 15, weight: .bold, design: .rounded))
                        .padding(.horizontal, 20).padding(.vertical, 12)
                        .background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                        .padding(.bottom, 30).transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    // MARK: Hero

    private var header: some View {
        HStack {
            Button(action: onBack) {
                Text("← Home").font(.system(size: 15, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 18).padding(.vertical, 9)
                    .background(.white.opacity(0.92), in: Capsule()).foregroundStyle(Clay.ink)
            }.buttonStyle(ClayPress())
            Spacer()
            Text("Profile").font(.display(30)).foregroundStyle(.white).softGlow()
            Spacer()
            LogoMark(width: 44)
        }
        .padding(.horizontal, 36).padding(.top, 20)
    }

    private var identityCard: some View {
        HStack(spacing: 22) {
            ZStack {
                Circle().fill(Clay.lime.opacity(0.95)).shadow(color: Clay.lime.tinted(-0.45), radius: 0, y: 5)
                WoollyMascot(size: 92)
            }
            .frame(width: 108, height: 108)
            VStack(alignment: .leading, spacing: 8) {
                if editingName {
                    HStack(spacing: 10) {
                        TextField("First name", text: $draftName)
                            .textFieldStyle(.plain).font(.display(32)).frame(maxWidth: 300)
                            .focused($nameFocused).onSubmit(saveName)
                            .padding(.bottom, 4).overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.7)).frame(height: 3) }
                        smallPill("Save", filled: true, action: saveName)
                        smallPill("Cancel", filled: false) { editingName = false }
                    }
                } else {
                    HStack(spacing: 12) {
                        Text(name.isEmpty ? "Friend" : name).font(.display(38)).tracking(-1)
                        smallPill("Edit name", filled: false) { draftName = name; editingName = true; nameFocused = true }
                    }
                }
                Text(experience.isEmpty ? "Welcome to Dirty Type" : experience)
                    .font(.system(size: 16, design: .rounded)).opacity(0.9)
                Text("Keyboard: \(layout)").font(.system(size: 13, weight: .semibold, design: .monospaced)).foregroundStyle(Clay.lime)
            }
            Spacer(minLength: 12)
            HStack(spacing: 12) {
                statBubble("candy", progress.totalStars, Clay.coral)
                statBubble("checkmark.circle.fill", progress.completed, Clay.mint)
                statBubble("trophy.fill", progress.unitsDone(), Clay.coral)
            }
        }
        .foregroundStyle(.white).softGlow()
        .padding(.horizontal, 24).padding(.vertical, 18)
        .background(RoundedRectangle(cornerRadius: 34, style: .continuous).fill(Color(red: 0.03, green: 0.25, blue: 0.16).opacity(0.8)))
        .overlay(RoundedRectangle(cornerRadius: 34, style: .continuous).stroke(.white.opacity(0.25), lineWidth: 1.5))
        .padding(.horizontal, 40)
    }

    private func smallPill(_ title: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 13, weight: .bold, design: .rounded))
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(filled ? AnyShapeStyle(Clay.lime) : AnyShapeStyle(.white.opacity(0.18)), in: Capsule())
                .foregroundStyle(filled ? Clay.ink : .white)
        }.buttonStyle(ClayPress())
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
                            goalCard.frame(width: 340)
                            aboutCard
                        }
                        stickerBook
                        grownUps
                        resetZone
                    }
                    .padding(.horizontal, 36).padding(.top, 26).padding(.bottom, 36)
                }
            }
            .padding(.horizontal, 28)
    }

    private var goalCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("YOUR GOAL").font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(2).opacity(0.65)
            Text(goal > 0 ? "\(goal)" : "—").font(.display(72)).monospacedDigit().frame(maxWidth: .infinity)
            Text("words per minute").font(.system(size: 14, weight: .semibold, design: .rounded)).opacity(0.7).frame(maxWidth: .infinity)
            Spacer(minLength: 0)
            HStack(spacing: 12) {
                stepButton("−") { goal = max(10, (goal == 0 ? 40 : goal) - 5) }
                Text("tap to adjust").font(.system(size: 12, design: .monospaced)).opacity(0.55).frame(maxWidth: .infinity)
                stepButton("+") { goal = min(200, (goal == 0 ? 40 : goal) + 5) }
            }
        }
        .foregroundStyle(Clay.ink)
        .padding(24).frame(maxWidth: .infinity, minHeight: 360, maxHeight: 360, alignment: .topLeading)
        .clay(Clay.lime)
    }

    // MARK: Stickers and grown-ups

    private var stickerBook: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("STICKER BOOK").font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(2).opacity(0.65)
                Spacer()
                Text("\(rewards.owned.count) of \(Rewards.stickers.count)").font(.system(size: 13, weight: .bold, design: .rounded)).opacity(0.7)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 128), spacing: 14)], spacing: 16) {
                ForEach(Rewards.stickers) { sticker in
                    let owned = rewards.owned.contains(sticker.id)
                    VStack(spacing: 8) {
                        StickerBadge(sticker: sticker, owned: owned)
                        Text(sticker.title).font(.system(size: 14, weight: .bold, design: .rounded))
                        Text(owned ? "Got it!" : sticker.hint).font(.system(size: 11, design: .rounded)).opacity(0.65)
                            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity)
                    .opacity(owned ? 1 : 0.8)
                }
            }
        }
        .foregroundStyle(Clay.ink)
        .padding(24).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.white.opacity(0.7)))
    }

    private var grownUps: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("FOR GROWN-UPS").font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(2).opacity(0.65)
            HStack(alignment: .top, spacing: 28) {
                VStack(alignment: .leading, spacing: 6) {
                    fact("Lessons finished", "\(progress.completed) of \(progress.total)")
                    fact("Candies collected", "\(progress.totalStars) of \(progress.maxStars)")
                    fact("Current streak", rewards.streak == 1 ? "1 day" : "\(rewards.streak) days")
                    fact("Best streak", rewards.bestStreak == 1 ? "1 day" : "\(rewards.bestStreak) days")
                    fact("Daily practice goal", "\(dailyMinutes) minutes")
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("Privacy").font(.system(size: 15, weight: .bold, design: .rounded))
                    Text("Dirty Type works fully offline. There are no accounts, ads, links or chat. Your child's name, answers and progress are saved only on this Mac, and Erase everything below removes all of it.")
                        .font(.system(size: 14, design: .rounded)).opacity(0.8).fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 10) {
                        Text("Music, sounds and voice").font(.system(size: 14, weight: .semibold, design: .rounded))
                        AudioControls()
                    }
                    Text("Want a more natural narrator? Open System Settings, then Accessibility, Spoken Content, System Voice, Manage Voices, and download a Premium or Enhanced voice such as Joelle or Ava. Each is a few hundred MB, so use home Wi-Fi. It will show up in the Narrator voice list.")
                        .font(.system(size: 13, design: .rounded)).opacity(0.75).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: 420, alignment: .leading)
            }
        }
        .foregroundStyle(Clay.ink)
        .padding(24).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Clay.sky.opacity(0.35)))
    }

    private func fact(_ label: String, _ value: String) -> some View {
        HStack(spacing: 10) {
            Text(label).font(.system(size: 14, design: .rounded)).opacity(0.75)
            Spacer(minLength: 12)
            Text(value).font(.system(size: 14, weight: .bold, design: .rounded))
        }
        .frame(width: 280)
    }

    private func stepButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(symbol).font(.system(size: 24, weight: .bold, design: .monospaced)).frame(width: 48, height: 48)
                .background(Clay.ink, in: Circle()).foregroundStyle(Clay.lime)
        }.buttonStyle(ClayPress())
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("ABOUT YOU").font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(2).opacity(0.65).padding(.bottom, 6)
            row("Why I'm here", purpose.isEmpty ? "Not set" : purpose, Answers.purposes) { purpose = $0 }
            Divider().opacity(0.4)
            row("How I type", experience.isEmpty ? "Not set" : experience, Answers.experiences) { experience = $0 }
            Divider().opacity(0.4)
            row("Daily practice", "\(dailyMinutes) minutes", Answers.minutes.map { "\($0) minutes" }) { dailyMinutes = Int($0.prefix(while: \.isNumber)) ?? 10 }
            Divider().opacity(0.4)
            row("Trips me up", hardest.isEmpty ? "Not set" : hardest, Answers.hardest) { hardest = $0 }
            row("Lesson text size", TextScale.name(textScale), TextScale.names) { textScale = TextScale.value($0) }
            row("Narrator voice", Speaker.shared.chosenName, Speaker.shared.available) {
                voiceName = $0
                Speaker.shared.say("Hi! I'm \($0). Let's learn to type together!", force: true)
            }
        }
        .foregroundStyle(Clay.ink)
        .padding(24).frame(maxWidth: .infinity, minHeight: 360, maxHeight: 360, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(.white.opacity(0.9))
            .shadow(color: .black.opacity(0.08), radius: 12, y: 8))
    }

    private func row(_ label: String, _ value: String, _ options: [String], pick: @escaping (String) -> Void) -> some View {
        HStack {
            Text(label).font(.system(size: 15, weight: .semibold, design: .rounded)).opacity(0.7)
            Spacer()
            Menu {
                ForEach(options, id: \.self) { option in Button(option) { pick(option) } }
            } label: {
                HStack(spacing: 6) {
                    Text(value).font(.system(size: 15, weight: .bold, design: .rounded)).lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down").font(.system(size: 10, weight: .bold))
                }
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(Clay.ink.opacity(0.08), in: Capsule())
            }
            .menuStyle(.borderlessButton).menuIndicator(.hidden).tint(Clay.ink).foregroundStyle(Clay.ink).fixedSize()
        }
        .padding(.vertical, 6)
    }

    private var resetZone: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("RESET").font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(2).opacity(0.65)
            HStack(alignment: .top, spacing: 18) {
                resetOption(title: "Reset progress", detail: "Clear all lesson candies and start the Learn track again. Your name, goal and answers stay.", button: "Reset progress", color: Clay.coral) { confirm = .progress }
                resetOption(title: "Erase everything", detail: "Wipe your profile and go through the welcome from the very beginning.", button: "Erase everything", color: Clay.ink) { confirm = .everything }
            }
        }
        .foregroundStyle(Clay.ink)
    }

    private func resetOption(title: String, detail: String, button: String, color: Color, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.display(24))
            Text(detail).font(.system(size: 14, design: .rounded)).opacity(0.75).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(action: action) {
                Text(button).font(.system(size: 15, weight: .bold, design: .rounded))
                    .padding(.horizontal, 20).padding(.vertical, 10)
                    .background(color, in: Capsule()).foregroundStyle(color == Clay.ink ? Clay.lime : Clay.ink)
            }.buttonStyle(ClayPress())
        }
        .padding(20).frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(.white.opacity(0.9)).shadow(color: .black.opacity(0.08), radius: 12, y: 8))
    }

    // MARK: Actions

    private func saveName() {
        let clean = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        name = String(clean.prefix(40))
        editingName = false
        show("Name updated")
    }

    private func show(_ message: String) {
        withAnimation { toast = message }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            withAnimation { toast = nil }
        }
    }

    private func confirmDialog(_ kind: Confirm) -> some View {
        let isAll = kind == .everything
        return ZStack {
            Color.black.opacity(0.45).ignoresSafeArea().onTapGesture { withAnimation { confirm = nil } }
            VStack(spacing: 14) {
                WoollyMascot(size: 100)
                Text(isAll ? "Erase everything?" : "Reset your progress?").font(.display(32)).multilineTextAlignment(.center)
                Text(isAll
                     ? "This deletes your name, goal, answers and every candy. You will go through the welcome again."
                     : "This clears all \(progress.totalStars) of your candies and lesson progress. Your name, goal and answers stay.")
                    .font(.system(size: 16, design: .rounded)).opacity(0.75).multilineTextAlignment(.center)
                HStack(spacing: 12) {
                    Button { withAnimation { confirm = nil } } label: {
                        Text("Cancel").font(.system(size: 15, weight: .bold, design: .rounded))
                            .padding(.horizontal, 24).padding(.vertical, 11).background(Clay.ink.opacity(0.1), in: Capsule())
                    }.buttonStyle(ClayPress()).keyboardShortcut(.cancelAction)
                    Button {
                        withAnimation { confirm = nil }
                        if isAll { onEraseAll() } else { progress.reset(); rewards.reset(); show("Progress reset") }
                    } label: {
                        Text(isAll ? "Yes, erase it all" : "Yes, reset").font(.system(size: 15, weight: .bold, design: .rounded))
                            .padding(.horizontal, 26).padding(.vertical, 11)
                            .background(Clay.coral, in: Capsule()).foregroundStyle(Clay.ink)
                    }.buttonStyle(ClayPress())
                }
            }
            .foregroundStyle(Clay.ink)
            .padding(32).frame(width: 440)
            .background(RoundedRectangle(cornerRadius: 36, style: .continuous).fill(Clay.cream).shadow(color: .black.opacity(0.3), radius: 30, y: 16))
            .transition(.scale(scale: 0.92).combined(with: .opacity))
        }
        .transition(.opacity)
    }
}
