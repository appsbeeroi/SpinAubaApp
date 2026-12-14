import SwiftUI

struct ZoneScale: View {
    let position: Double
    let band: (low: Double, high: Double)
    let zone: RideViewModel.Zone
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            let h = proxy.size.height
            let bandTop = h * (1 - band.high)
            let bandHeight = max(h * (band.high - band.low), 12)
            ZStack(alignment: .top) {
                track
                ticks(height: h)
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.zone.opacity(zone == .inBand ? 0.95 : 0.6))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.4), lineWidth: 1)
                    }
                    .frame(width: 30, height: bandHeight)
                    .offset(y: bandTop)
                    .shadow(color: Color.zone.opacity(zone == .inBand ? 0.8 : 0.3), radius: 14)
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: band.low)
                marker
                    .offset(y: h * (1 - position) - 7)
                    .animation(.interactiveSpring(response: 0.18, dampingFraction: 0.8), value: position)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var track: some View {
        Capsule()
            .fill(LinearGradient(colors: [Color.hot.opacity(0.55), Color.low.opacity(0.9), Color.low.opacity(0.5)], startPoint: .top, endPoint: .bottom))
            .frame(width: 30)
            .overlay {
                Capsule().strokeBorder(Color.hairline, lineWidth: 1)
            }
    }

    private func ticks(height: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<11, id: \.self) { index in
                Rectangle()
                    .fill(Color.white.opacity(index % 5 == 0 ? 0.3 : 0.12))
                    .frame(width: index % 5 == 0 ? 14 : 8, height: 1)
                    .frame(maxHeight: .infinity)
            }
        }
        .frame(height: height)
        .offset(x: 26)
    }

    private var marker: some View {
        HStack(spacing: 0) {
            Capsule()
                .fill(Color.snow)
                .frame(width: 50, height: 14)
                .overlay {
                    Capsule().fill(color).padding(3)
                }
                .shadow(color: color, radius: 10)
        }
    }
}

struct ResistanceDial: View {
    let angle: Double
    let spin: Double
    let glow: Color
    let stopName: String
    let onDrag: (Double) -> Void

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [glow.opacity(0.35), .clear], center: .center, startRadius: size * 0.2, endRadius: size * 0.62))
                    .scaleEffect(1.25)
                Circle()
                    .trim(from: 0, to: 0.18)
                    .stroke(LinearGradient(colors: [glow.opacity(0), glow], startPoint: .leading, endPoint: .trailing), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(spin))
                    .frame(width: size + 14, height: size + 14)
                Circle()
                    .trim(from: 0.5, to: 0.62)
                    .stroke(glow.opacity(0.5), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .rotationEffect(.degrees(spin))
                    .frame(width: size + 14, height: size + 14)
                Image(.flywheelDial)
                    .resizable()
                    .scaledToFit()
                    .rotationEffect(.degrees(angle))
                    .animation(.spring(response: 0.35, dampingFraction: 0.6), value: angle)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let dx = value.location.x - proxy.size.width / 2
                        let dy = value.location.y - proxy.size.height / 2
                        let degrees = atan2(dx, -dy) * 180 / .pi
                        onDrag(degrees)
                    }
            )
        }
    }
}

struct PedalKey: View {
    let pulse: Int
    let action: () -> Void
    @GestureState private var isDown = false
    @Environment(\.studioTight) private var tight

    var body: some View {
        ZStack {
            Capsule(style: .continuous)
                .fill(LinearGradient(colors: [.azure, .blueDeep], startPoint: .top, endPoint: .bottom))
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(Color.white.opacity(0.3), lineWidth: 1)
                }
                .shadow(color: Color.azure.opacity(isDown ? 0.9 : 0.5), radius: isDown ? 26 : 16, y: isDown ? 2 : 10)
            HStack(spacing: 14) {
                Image(.tabFloorFill)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 30, height: 30)
                    .rotationEffect(.degrees(Double(pulse) * 30))
                    .animation(.spring(response: 0.25, dampingFraction: 0.5), value: pulse)
                Text("PEDAL")
                    .font(.display(tight ? 24 : 32))
                    .tracking(3)
                    .slanted(0.14)
            }
            .foregroundStyle(Color.snow)
        }
        .frame(height: tight ? 64 : 84)
        .scaleEffect(isDown ? 0.96 : 1)
        .animation(.spring(response: 0.18, dampingFraction: 0.6), value: isDown)
        .contentShape(Capsule())
        .gesture(
            DragGesture(minimumDistance: 0)
                .updating($isDown) { _, state, _ in
                    if !state {
                        state = true
                        DispatchQueue.main.async {
                            action()
                        }
                    }
                }
        )
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Pedal")
    }
}
