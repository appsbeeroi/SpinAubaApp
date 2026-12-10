import SwiftUI

struct RideFinishView: View {
    @ObservedObject var viewModel: RideViewModel
    @State private var reveal = false

    var body: some View {
        ZStack {
            SnowfallLayer(count: 40, speed: 1.3, opacity: 0.8)
            VStack(spacing: 0) {
                header
                ScrollView {
                    content
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.6).delay(0.2)) {
                reveal = true
            }
        }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text("CLASS DONE")
                    .font(.studio(12, .bold))
                    .tracking(2.4)
                    .foregroundStyle(Color.blueLift)
                Text(viewModel.finishHeadline)
                    .font(.display(40))
                    .foregroundStyle(Color.snow)
                    .slanted(0.12)
                    .wraps()
            }
            Spacer(minLength: 8)
            RoundIconButton(systemName: "xmark", size: 42) {
                viewModel.requestDiscardFinish()
            }
        }
        .padding(.top, 16)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private var content: some View {
        VStack(spacing: 20) {
            score
            ribbon
            summary
            legs
            note
            actions
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 40)
    }

    private var score: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                ForEach(0..<3, id: \.self) { index in
                    Image(index < viewModel.finalStars ? .starFull : .starEmpty)
                        .resizable()
                        .frame(width: index == 1 ? 84 : 64, height: index == 1 ? 84 : 64)
                        .offset(y: index == 1 ? -14 : 0)
                        .scaleEffect(reveal ? 1 : 0.1)
                        .rotationEffect(.degrees(reveal ? 0 : -60))
                        .animation(.spring(response: 0.6, dampingFraction: 0.5).delay(0.25 + Double(index) * 0.15), value: reveal)
                        .shadow(color: index < viewModel.finalStars ? Color.azure.opacity(0.8) : .clear, radius: 16)
                }
            }
            Text(StudioFormat.percent(viewModel.finalScore))
                .font(.display(96))
                .foregroundStyle(LinearGradient(colors: [.snow, .blueLift], startPoint: .top, endPoint: .bottom))
                .slanted(0.1)
            Text("of \(viewModel.studioClass.title) spent in the green band")
                .font(.studio(16, .semibold))
                .foregroundStyle(Color.mist)
                .multilineTextAlignment(.center)
                .wraps()
        }
        .padding(.top, 10)
    }

    private var ribbon: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "Block by block")
            BlockRibbon(blocks: viewModel.blocks, height: 58, scores: viewModel.blockScores)
            HStack(spacing: 12) {
                legend(.zone, "85%+")
                legend(.azure, "60–84%")
                legend(.blueDeep, "35–59%")
                legend(.low, "Under 35%")
            }
        }
        .glassPanel()
    }

    private func legend(_ color: Color, _ title: String) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 12, height: 12)
            Text(title)
                .font(.studio(13))
                .foregroundStyle(Color.mist)
                .wraps()
        }
    }

    private var summary: some View {
        HStack(spacing: 10) {
            ForEach(viewModel.finishSummary) { item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title.uppercased())
                        .font(.studio(10, .bold))
                        .tracking(1.4)
                        .foregroundStyle(Color.dusk)
                        .wraps()
                    Text(item.value)
                        .font(.display(24, .heavy))
                        .foregroundStyle(Color.snow)
                        .wraps()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.ink.opacity(0.8)))
            }
        }
    }

    private var legs: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "How did the legs feel")
            HStack(spacing: 8) {
                ForEach(LegFeel.allCases) { feel in
                    ChoiceChip(title: feel.title, isOn: viewModel.finishLegs == feel) {
                        viewModel.selectLegs(feel)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var note: some View {
        StudioField(title: "Note for the Log", text: $viewModel.finishNote, prompt: "What worked, what burned", axis: .vertical)
    }

    private var actions: some View {
        VStack(spacing: 10) {
            GlowButton(title: "Save to Log", icon: .iconSpark) {
                viewModel.saveRun()
            }
            GhostButton(title: "Drop this result", tint: .hot) {
                viewModel.requestDiscardFinish()
            }
        }
    }
}
