import SwiftUI

struct RidePausePanel: View {
    @ObservedObject var viewModel: RideViewModel

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.night.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture { viewModel.togglePause() }
            panel
        }
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 16) {
            title
            stats
            shift
            actions
        }
        .padding(22)
        .background {
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(Color.ink)
                .overlay {
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .strokeBorder(LinearGradient.frostLine, lineWidth: 1)
                }
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private var title: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("PAUSED")
                .font(.studio(12, .bold))
                .tracking(2.4)
                .foregroundStyle(Color.blueLift)
            Text("Catch your breath")
                .font(.display(34))
                .foregroundStyle(Color.snow)
                .slanted(0.1)
                .wraps()
            Text("The block clock is frozen and your cadence slowly fades. Nothing is added to the score while you rest.")
                .font(.studio(15))
                .foregroundStyle(Color.mist)
                .wraps()
        }
    }

    private var stats: some View {
        HStack(spacing: 10) {
            stat("In the band", viewModel.liveScoreText)
            stat("Block", "\(viewModel.blockIndex + 1)/\(viewModel.blocks.count)")
            stat("Left", viewModel.remainingText)
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.studio(10, .bold))
                .tracking(1.4)
                .foregroundStyle(Color.dusk)
                .wraps()
            Text(value)
                .font(.display(26, .heavy))
                .foregroundStyle(Color.snow)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.glass))
    }

    private var shift: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "Band shift", detail: viewModel.bandShiftUsed ? "Used" : "Once per ride")
            HStack(spacing: 8) {
                ForEach(viewModel.shiftOptions, id: \.self) { delta in
                    ChoiceChip(
                        title: delta == 0 ? "0" : (delta > 0 ? "+\(delta)" : "\(delta)"),
                        isOn: viewModel.bandShiftUsed && viewModel.bandShift == delta,
                        tint: .zone
                    ) {
                        viewModel.requestShift(delta)
                    }
                    .disabled(viewModel.bandShiftUsed)
                    .opacity(viewModel.bandShiftUsed && viewModel.bandShift != delta ? 0.4 : 1)
                }
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            GlowButton(title: "Resume ride") {
                viewModel.togglePause()
            }
            HStack(spacing: 10) {
                GhostButton(title: "Skip block", tint: .mist) {
                    viewModel.requestSkip()
                }
                GhostButton(title: "Leave", tint: .hot) {
                    viewModel.requestLeave()
                }
            }
        }
    }
}
