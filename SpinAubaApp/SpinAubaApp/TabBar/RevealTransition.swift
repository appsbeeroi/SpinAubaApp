import SwiftUI

struct FrostReveal: ViewModifier, Animatable {
    var progress: CGFloat
    var origin: UnitPoint

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content
            .scaleEffect(0.94 + 0.06 * progress, anchor: origin)
            .blur(radius: (1 - progress) * 10)
            .mask {
                GeometryReader { proxy in
                    let diagonal = hypot(proxy.size.width, proxy.size.height)
                    let radius = max(diagonal * 1.25 * progress, 1)
                    Circle()
                        .frame(width: radius * 2, height: radius * 2)
                        .position(x: proxy.size.width * origin.x, y: proxy.size.height * origin.y)
                }
                .ignoresSafeArea()
            }
    }
}

struct DriftAway: ViewModifier, Animatable {
    var progress: CGFloat
    var direction: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content
            .scaleEffect(1 - 0.08 * progress)
            .offset(x: -direction * 40 * progress)
            .opacity(1 - Double(progress))
            .blur(radius: progress * 6)
    }
}

extension AnyTransition {
    static func frostReveal(from origin: UnitPoint, travel: Int) -> AnyTransition {
        .asymmetric(
            insertion: .modifier(active: FrostReveal(progress: 0, origin: origin), identity: FrostReveal(progress: 1, origin: origin)),
            removal: .modifier(active: DriftAway(progress: 1, direction: travel >= 0 ? 1 : -1), identity: DriftAway(progress: 0, direction: travel >= 0 ? 1 : -1))
        )
    }
}
