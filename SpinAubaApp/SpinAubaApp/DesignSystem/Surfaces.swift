import SwiftUI

extension LinearGradient {
    @MainActor static var iris: LinearGradient {
        LinearGradient(colors: [.blueLift, .azure, .blueDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var frostLine: LinearGradient {
        LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom)
    }
}

struct GlassPanel: ViewModifier {
    var radius: CGFloat
    var tint: Color
    var padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color.ink.opacity(0.78))
                    .overlay {
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .fill(
                                RadialGradient(colors: [tint.opacity(0.22), .clear], center: .topLeading, startRadius: 0, endRadius: 260)
                            )
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .strokeBorder(LinearGradient.frostLine, lineWidth: 1)
                    }
            }
    }
}

extension View {
    func glassPanel(radius: CGFloat = 26, tint: Color = .azure, padding: CGFloat = 18) -> some View {
        modifier(GlassPanel(radius: radius, tint: tint, padding: padding))
    }
}

struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.95

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(.spring(response: 0.28, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

private struct StudioTightKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var studioTight: Bool {
        get { self[StudioTightKey.self] }
        set { self[StudioTightKey.self] = newValue }
    }
}

struct StudioMeasure: ViewModifier {
    func body(content: Content) -> some View {
        GeometryReader { proxy in
            content
                .environment(\.studioTight, proxy.size.height > 0 && proxy.size.height < 740)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

struct StudioBackdrop: View {
    let image: ImageResource

    var body: some View {
        GeometryReader { proxy in
            Image(image)
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
        }
        .ignoresSafeArea()
    }
}
