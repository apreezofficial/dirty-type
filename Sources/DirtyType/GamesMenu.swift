import SwiftUI

/// Pick a game. Each card shows the best score so far.
struct GamesMenuView: View {
    let onBack: () -> Void
    let onRain: () -> Void
    let onRunner: () -> Void
    let onJar: () -> Void
    let onDuel: () -> Void
    @EnvironmentObject private var rewards: Rewards

    var body: some View {
        ZStack {
            KidMeadow()
            VStack(spacing: 0) {
                header
                Spacer(minLength: 0)
                sheet
                Spacer(minLength: 0)
            }
        }
    }

    private var header: some View {
        HStack {
            Button(action: onBack) {
                Text("← Home").font(.system(size: 15, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 18).padding(.vertical, 9)
                    .background(.white.opacity(0.92), in: Capsule()).foregroundStyle(Clay.ink)
            }.buttonStyle(ClayPress())
            Spacer()
            Text("Pick a game!").font(.kid(30)).foregroundStyle(Clay.ink)
                .padding(.horizontal, 28).padding(.vertical, 8).background(.white, in: Capsule())
            Spacer()
            AudioControls()
        }
        .padding(.horizontal, 28).padding(.top, 20)
    }

    private var sheet: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 26), GridItem(.flexible(), spacing: 26)], spacing: 28) {
            card("Word Rain", Clay.sky, best: rewards.rainBest, action: onRain) {
                Image(systemName: "cloud.rain.fill").font(.system(size: 74)).foregroundStyle(.white)
            }
            card("Key Runner", Clay.lime, best: rewards.runnerBest, action: onRunner) { WoollyMascot(size: 104) }
            card("Candy Jar", Clay.coral, best: rewards.bestScore("jar"), action: onJar) {
                HStack(spacing: -8) {
                    Candy(color: Clay.sun, size: 58).rotationEffect(.degrees(-18))
                    Candy(color: Clay.lime, size: 74)
                    Candy(color: Clay.sky, size: 58).rotationEffect(.degrees(18))
                }
            }
            card("Spear Duel", Clay.lilac, best: rewards.bestScore("duel"), action: onDuel) {
                GoatFigure().frame(width: 130, height: 110)
            }
        }
        .padding(.horizontal, 48)
    }

    private func card<Art: View>(_ title: String, _ color: Color, best: Int, action: @escaping () -> Void,
                                 @ViewBuilder art: () -> Art) -> some View {
        let art = art()
        return Button(action: action) {
            VStack(spacing: 8) {
                art.frame(height: 112)
                Text(title).font(.kid(32)).lineLimit(1).minimumScaleFactor(0.7)
                Pill(icon: "trophy.fill", text: best > 0 ? "Best \(best)" : "New!")
            }
            .foregroundStyle(Clay.ink)
            .frame(maxWidth: .infinity).padding(.vertical, 20).clay(color, radius: 40)
        }
        .buttonStyle(ClayPress())
        .onHover { if $0 { SoundFX.shared.play(.hover) } }
        .accessibilityLabel(title)
    }
}
