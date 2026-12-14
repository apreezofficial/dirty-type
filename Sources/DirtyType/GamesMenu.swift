import SwiftUI

/// Pick a game. Each card shows the best score so far.
struct GamesMenuView: View {
    let onBack: () -> Void
    let onRain: () -> Void
    let onRunner: () -> Void
    @EnvironmentObject private var rewards: Rewards

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                ClayBackdrop(showProps: false)
                VStack {
                    header
                    Spacer()
                }
                sheet.frame(height: max(430, geo.size.height * 0.62))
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
            Text("Games").font(.display(34)).foregroundStyle(.white).softGlow()
            Spacer()
            AudioControls()
        }
        .padding(.horizontal, 28).padding(.top, 20)
    }

    private var sheet: some View {
        UnevenRoundedRectangle(topLeadingRadius: 46, topTrailingRadius: 46)
            .fill(Clay.cream)
            .shadow(color: .black.opacity(0.18), radius: 24, x: 0, y: -6)
            .overlay(alignment: .top) {
                VStack(alignment: .leading, spacing: 18) {
                    Text("PICK A GAME").font(.system(size: 13, weight: .bold, design: .monospaced)).tracking(2.5)
                        .foregroundStyle(Clay.ink.opacity(0.7))
                    HStack(spacing: 24) {
                        ClayCard(title: "Word Rain", subtitle: "Type each falling word to pop it before it lands.",
                                 color: Clay.sky, action: onRain) {
                            Image(systemName: "cloud.rain.fill").font(.system(size: 62)).foregroundStyle(.white)
                        } foot: {
                            Pill(icon: "trophy.fill", text: rewards.rainBest > 0 ? "Best \(rewards.rainBest)" : "Not played yet")
                        }
                        ClayCard(title: "Key Runner", subtitle: "Press the letter to help Woolly jump over each obstacle.",
                                 color: Clay.lime, action: onRunner) {
                            Image(systemName: "figure.run").font(.system(size: 62)).foregroundStyle(Clay.ink)
                        } foot: {
                            Pill(icon: "trophy.fill", text: rewards.runnerBest > 0 ? "Best \(rewards.runnerBest)" : "Not played yet")
                        }
                    }
                    .frame(maxHeight: 300)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 36).padding(.top, 28).padding(.bottom, 30)
            }
            .padding(.horizontal, 28)
    }
}
