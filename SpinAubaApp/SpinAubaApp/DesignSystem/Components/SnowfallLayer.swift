import SwiftUI

struct SnowfallLayer: View {
    var count: Int = 46
    var speed: Double = 1
    var opacity: Double = 0.8

    private struct Flake {
        let x: Double
        let size: Double
        let drift: Double
        let rate: Double
        let offset: Double
    }

    private var flakes: [Flake] {
        var seed: UInt64 = 0x5EED_A0BA
        func next() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 33) / Double(UInt32.max >> 1)
        }
        return (0..<count).map { _ in
            Flake(x: next(), size: 1.2 + next() * 3.2, drift: 8 + next() * 22, rate: 0.03 + next() * 0.05, offset: next())
        }
    }

    var body: some View {
        let items = flakes
        TimelineView(.animation) { context in
            let time = context.date.timeIntervalSinceReferenceDate * speed
            Canvas { canvas, size in
                for flake in items {
                    let progress = (time * flake.rate + flake.offset).truncatingRemainder(dividingBy: 1)
                    let y = progress * (size.height + 40) - 20
                    let x = flake.x * size.width + sin(time * 0.6 + flake.offset * 12) * flake.drift
                    let rect = CGRect(x: x, y: y, width: flake.size, height: flake.size)
                    let alpha = opacity * (0.35 + flake.size / 6)
                    canvas.fill(Path(ellipseIn: rect), with: .color(.white.opacity(alpha)))
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
