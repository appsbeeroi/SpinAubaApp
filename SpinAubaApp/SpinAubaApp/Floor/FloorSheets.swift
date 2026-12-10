import SwiftUI

struct FloorClassPicker: View {
    @ObservedObject var viewModel: FloorViewModel

    var body: some View {
        StudioSheet(kicker: "Tonight", title: "Pick a class", onClose: { viewModel.showsClassPicker = false }) {
            VStack(alignment: .leading, spacing: 22) {
                ForEach(viewModel.pickerSections) { section in
                    VStack(alignment: .leading, spacing: 10) {
                        SectionLabel(title: section.line.title, detail: section.line.caption)
                        ForEach(section.classes) { item in
                            row(item)
                        }
                    }
                }
            }
        }
    }

    private func row(_ item: StudioClass) -> some View {
        let isOn = viewModel.isTonight(item)
        return Button {
            viewModel.chooseClass(item)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title)
                            .font(.display(24, .heavy))
                            .foregroundStyle(Color.snow)
                            .multilineTextAlignment(.leading)
                            .wraps()
                        Text(viewModel.meta(for: item))
                            .font(.studio(14))
                            .foregroundStyle(Color.dusk)
                            .wraps()
                    }
                    Spacer(minLength: 8)
                    StarRow(stars: viewModel.stars(for: item), size: 15)
                }
                BlockRibbon(blocks: item.blocks, height: 34)
            }
            .padding(16)
            .background {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(isOn ? Color.blueDeep.opacity(0.45) : Color.night.opacity(0.5))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(isOn ? Color.blueLift.opacity(0.7) : Color.hairline, lineWidth: isOn ? 1.5 : 1)
                    }
            }
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }
}

struct FloorMidnightEditor: View {
    @ObservedObject var viewModel: FloorViewModel

    var body: some View {
        StudioSheet(kicker: "Tonight only", title: "Midnight block", onClose: { viewModel.showsMidnightEditor = false }) {
            VStack(alignment: .leading, spacing: 14) {
                Text("This block is added to the end of tonight's ride. It never changes your classes and it is gone tomorrow.")
                    .font(.studio(15))
                    .foregroundStyle(Color.mist)
                    .wraps()
                StudioField(title: "Name", text: $viewModel.draftName, prompt: "Midnight push")
                NumberDial(title: "Target", value: $viewModel.draftTarget, range: 40...140, unit: "RPM")
                NumberDial(title: "Band low", value: $viewModel.draftLow, range: 30...140, unit: "RPM")
                NumberDial(title: "Band high", value: $viewModel.draftHigh, range: 40...150, unit: "RPM")
                NumberDial(title: "Duration", value: $viewModel.draftDuration, range: 15...300, step: 15, unit: "sec")
                FrostToggle(title: "Hill block", detail: "Shows taller on the ribbon. Turn the resistance up for it.", isOn: $viewModel.draftHill)
                    .padding(.vertical, 4)
                if let error = viewModel.draftError {
                    Text(error)
                        .font(.studio(14, .semibold))
                        .foregroundStyle(Color.hot)
                        .wraps()
                }
                GlowButton(title: "Save for tonight", icon: .iconSpark) {
                    viewModel.saveMidnight()
                }
                .padding(.top, 6)
                if viewModel.midnight != nil {
                    GhostButton(title: "Remove block", tint: .hot) {
                        viewModel.requestRemoveMidnight()
                    }
                }
            }
        }
    }
}

struct FloorNightEditor: View {
    @ObservedObject var viewModel: FloorViewModel

    var body: some View {
        StudioSheet(kicker: "Countdown", title: "Your night", onClose: { viewModel.showsNightEditor = false }) {
            VStack(spacing: 18) {
                HStack(spacing: 14) {
                    RoundIconButton(systemName: "chevron.left", size: 44) {
                        viewModel.shiftNight(by: -1)
                    }
                    VStack(spacing: 2) {
                        Text("\(viewModel.daysToNight)")
                            .font(.display(64))
                            .foregroundStyle(Color.snow)
                            .contentTransition(.numericText(value: Double(viewModel.daysToNight)))
                            .animation(.snappy, value: viewModel.daysToNight)
                        Text(viewModel.nightText)
                            .font(.studio(15, .semibold))
                            .foregroundStyle(Color.mist)
                            .multilineTextAlignment(.center)
                            .wraps()
                    }
                    .frame(maxWidth: .infinity)
                    RoundIconButton(systemName: "chevron.right", size: 44) {
                        viewModel.shiftNight(by: 1)
                    }
                }
                HStack(spacing: 8) {
                    ChoiceChip(title: "New Year's Eve", isOn: false) {
                        viewModel.setNightToEve()
                    }
                    ChoiceChip(title: "In 7 nights", isOn: viewModel.daysToNight == 7) {
                        viewModel.setNight(inDays: 7)
                    }
                    ChoiceChip(title: "In 14", isOn: viewModel.daysToNight == 14) {
                        viewModel.setNight(inDays: 14)
                    }
                }
            }
        }
    }
}
