import SwiftUI

struct BayStopEditor: View {
    @ObservedObject var viewModel: BayViewModel

    var body: some View {
        StudioSheet(kicker: "Resistance", title: "Name your stops", onClose: { viewModel.showsStopEditor = false }) {
            VStack(alignment: .leading, spacing: 12) {
                Text("These names show next to the flywheel while you ride. Lowest stop first.")
                    .font(.studio(15))
                    .foregroundStyle(Color.mist)
                    .wraps()
                ForEach(viewModel.draftStops.indices, id: \.self) { index in
                    StudioField(title: "Stop \(index + 1)", text: $viewModel.draftStops[index], prompt: StudioStore.defaultStopName(for: index))
                }
                GlowButton(title: "Save names") {
                    viewModel.saveStops()
                }
                .padding(.top, 6)
            }
        }
    }
}

struct BayRulesSheet: View {
    @ObservedObject var viewModel: BayViewModel

    var body: some View {
        StudioSheet(kicker: "Scoring", title: "Rules", onClose: { viewModel.showsRules = false }) {
            VStack(alignment: .leading, spacing: 14) {
                NumberDial(title: "Grace outside the band", value: $viewModel.draftGrace, range: 0...10, unit: "sec")
                SectionLabel(title: "Share of time in the band")
                starDial(1, value: $viewModel.draftOne)
                starDial(2, value: $viewModel.draftTwo)
                starDial(3, value: $viewModel.draftThree)
                if let error = viewModel.rulesError {
                    Text(error)
                        .font(.studio(14, .semibold))
                        .foregroundStyle(Color.hot)
                        .wraps()
                }
                GlowButton(title: "Save rules") {
                    viewModel.saveRules()
                }
                GhostButton(title: "Restore studio rules", tint: .blueLift) {
                    viewModel.requestResetRules()
                }
            }
        }
    }

    private func starDial(_ stars: Int, value: Binding<Int>) -> some View {
        HStack(spacing: 10) {
            StarRow(stars: stars, size: 16, spacing: 2)
                .frame(width: 58, alignment: .leading)
            NumberDial(title: stars == 1 ? "One star" : "\(stars) stars", value: value, range: 5...100, step: 5, unit: "%")
        }
    }
}
