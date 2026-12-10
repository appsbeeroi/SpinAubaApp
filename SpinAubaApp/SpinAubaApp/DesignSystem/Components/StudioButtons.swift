import SwiftUI

struct GlowButton: View {
    let title: String
    var icon: ImageResource? = nil
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            SoundBoard.shared.play(.tap)
            action()
        } label: {
            label
        }
        .buttonStyle(PressableStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
    }

    private var label: some View {
        HStack(spacing: 10) {
            if let icon {
                Image(icon)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
            }
            Text(title.uppercased())
                .font(.display(22, .heavy))
                .tracking(1.2)
                .multilineTextAlignment(.center)
                .wraps()
        }
        .foregroundStyle(Color.snow)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, 20)
        .background {
            Capsule(style: .continuous)
                .fill(LinearGradient.iris)
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                        .blendMode(.overlay)
                }
                .shadow(color: Color.azure.opacity(0.55), radius: 18, y: 8)
        }
    }
}

struct GhostButton: View {
    let title: String
    var tint: Color = .snow
    var icon: ImageResource? = nil
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            SoundBoard.shared.play(.tap)
            action()
        } label: {
            HStack(spacing: 8) {
                if let icon {
                    Image(icon)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 16, height: 16)
                }
                Text(title)
                    .font(.studio(16, .semibold))
                    .multilineTextAlignment(.center)
                    .wraps()
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .padding(.horizontal, 14)
            .background {
                Capsule(style: .continuous)
                    .fill(Color.glass)
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(tint.opacity(0.28), lineWidth: 1)
                    }
            }
        }
        .buttonStyle(PressableStyle())
    }
}

struct RoundIconButton: View {
    let systemName: String
    var size: CGFloat = 40
    var tint: Color = .snow
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            SoundBoard.shared.play(.tap)
            action()
        } label: {
            Image(systemName: systemName)
                .font(.system(size: size * 0.38, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .background {
                    Circle()
                        .fill(Color.glass)
                        .overlay {
                            Circle().strokeBorder(Color.hairline, lineWidth: 1)
                        }
                }
        }
        .buttonStyle(PressableStyle(scale: 0.88))
    }
}

struct ChoiceChip: View {
    let title: String
    let isOn: Bool
    var icon: ImageResource? = nil
    var tint: Color = .azure
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.select()
            SoundBoard.shared.play(.tap)
            action()
        } label: {
            HStack(spacing: 6) {
                if let icon {
                    Image(icon)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 15, height: 15)
                }
                Text(title)
                    .font(.studio(15, .semibold))
                    .multilineTextAlignment(.center)
                    .wraps()
            }
            .foregroundStyle(isOn ? Color.snow : Color.mist)
            .padding(.vertical, 9)
            .padding(.horizontal, 14)
            .background {
                Capsule(style: .continuous)
                    .fill(isOn ? tint.opacity(0.85) : Color.glass)
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(isOn ? Color.white.opacity(0.3) : Color.hairline, lineWidth: 1)
                    }
                    .shadow(color: isOn ? tint.opacity(0.45) : .clear, radius: 10, y: 4)
            }
        }
        .buttonStyle(PressableStyle())
    }
}
