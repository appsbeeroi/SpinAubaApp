import SwiftUI

struct StudioSheet<Content: View>: View {
    let kicker: String
    let title: String
    let onClose: () -> Void
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            grabber
            header
            ScrollView {
                content()
                    .padding(.horizontal, 20)
                    .padding(.top, 6)
                    .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .background {
            ZStack {
                Color.ink
                RadialGradient(colors: [Color.blueDeep.opacity(0.35), .clear], center: .topTrailing, startRadius: 0, endRadius: 420)
            }
            .ignoresSafeArea()
        }
        .dialogHost()
    }

    private var grabber: some View {
        Capsule()
            .fill(Color.hairline)
            .frame(width: 44, height: 5)
            .padding(.top, 10)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(kicker.uppercased())
                    .font(.studio(12, .bold))
                    .tracking(2.2)
                    .foregroundStyle(Color.blueLift)
                    .wraps()
                Text(title)
                    .font(.display(32))
                    .foregroundStyle(Color.snow)
                    .slanted(0.1)
                    .wraps()
            }
            Spacer(minLength: 8)
            RoundIconButton(systemName: "xmark", size: 38, action: onClose)
        }
        .padding(.top, 16)
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
    }
}

extension View {
    func studioSheetStyle() -> some View {
        presentationDragIndicator(.hidden)
            .presentationCornerRadius(36)
            .presentationBackground(Color.ink)
    }
}

struct StudioField: View {
    let title: String
    @Binding var text: String
    var prompt: String = ""
    var axis: Axis = .horizontal

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.studio(11, .bold))
                .tracking(1.8)
                .foregroundStyle(Color.dusk)
                .wraps()
            TextField("", text: $text, prompt: Text(prompt).foregroundStyle(Color.dusk.opacity(0.7)), axis: axis)
                .font(.studio(17, .semibold))
                .foregroundStyle(Color.snow)
                .tint(Color.blueLift)
                .padding(.vertical, 14)
                .padding(.horizontal, 16)
                .background {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.night.opacity(0.6))
                        .overlay {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(Color.hairline, lineWidth: 1)
                        }
                }
        }
    }
}

struct NumberDial: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    var step: Int = 1
    var unit: String = ""

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.studio(11, .bold))
                    .tracking(1.8)
                    .foregroundStyle(Color.dusk)
                    .wraps()
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(value)")
                        .font(.display(30))
                        .foregroundStyle(Color.snow)
                        .contentTransition(.numericText(value: Double(value)))
                    if !unit.isEmpty {
                        Text(unit)
                            .font(.studio(14, .semibold))
                            .foregroundStyle(Color.mist)
                            .wraps()
                    }
                }
            }
            Spacer(minLength: 8)
            stepButton("minus", delta: -step)
            stepButton("plus", delta: step)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 16)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.night.opacity(0.55))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.hairline, lineWidth: 1)
                }
        }
    }

    private func stepButton(_ symbol: String, delta: Int) -> some View {
        Button {
            Haptics.select()
            withAnimation(.snappy) {
                value = min(max(value + delta, range.lowerBound), range.upperBound)
            }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(Color.snow)
                .frame(width: 42, height: 42)
                .background {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.azure.opacity(0.35))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                        }
                }
        }
        .buttonStyle(PressableStyle(scale: 0.86))
        .buttonRepeatBehavior(.enabled)
    }
}

struct FrostToggle: View {
    let title: String
    var detail: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        Button {
            Haptics.select()
            SoundBoard.shared.play(.tap)
            withAnimation(.spring(response: 0.32, dampingFraction: 0.7)) {
                isOn.toggle()
            }
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.studio(17, .semibold))
                        .foregroundStyle(Color.snow)
                        .multilineTextAlignment(.leading)
                        .wraps()
                    if let detail {
                        Text(detail)
                            .font(.studio(14))
                            .foregroundStyle(Color.dusk)
                            .multilineTextAlignment(.leading)
                            .wraps()
                    }
                }
                Spacer(minLength: 8)
                track
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }

    private var track: some View {
        Capsule()
            .fill(isOn ? AnyShapeStyle(LinearGradient.iris) : AnyShapeStyle(Color.low))
            .frame(width: 54, height: 32)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(Color.snow)
                    .frame(width: 26, height: 26)
                    .overlay {
                        Image(.iconSnowflake)
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 13, height: 13)
                            .foregroundStyle(isOn ? Color.azure : Color.dusk)
                            .rotationEffect(.degrees(isOn ? 60 : 0))
                    }
                    .padding(3)
            }
    }
}
