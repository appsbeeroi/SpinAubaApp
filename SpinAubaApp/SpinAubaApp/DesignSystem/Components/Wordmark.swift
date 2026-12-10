import SwiftUI

struct Swoosh: Shape {
    var facesRight: Bool = true
    var thickness: CGFloat = 0.34

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        let sign: CGFloat = facesRight ? 1 : -1
        let baseX = facesRight ? rect.minX : rect.maxX
        let top = CGPoint(x: baseX, y: rect.minY)
        let bottom = CGPoint(x: baseX, y: rect.maxY)
        path.move(to: top)
        path.addQuadCurve(to: bottom, control: CGPoint(x: baseX + sign * w * 2, y: rect.midY))
        path.addQuadCurve(to: top, control: CGPoint(x: baseX + sign * w * 2 * (1 - thickness), y: rect.midY + h * 0.02))
        path.closeSubpath()
        return path
    }
}

struct SwooshFan: View {
    var facesRight: Bool
    var count: Int = 3
    var height: CGFloat
    var phase: Double = 1

    var body: some View {
        HStack(spacing: height * 0.05) {
            ForEach(0..<count, id: \.self) { index in
                let order = facesRight ? index : count - 1 - index
                let scale = 1 - CGFloat(order) * 0.16
                Swoosh(facesRight: facesRight)
                    .fill(facesRight ? AnyShapeStyle(Color.snow) : AnyShapeStyle(LinearGradient.iris))
                    .frame(width: height * 0.16, height: height * scale)
                    .opacity((1 - Double(order) * 0.22) * phase)
                    .offset(x: CGFloat(1 - phase) * (facesRight ? -18 : 18) * CGFloat(order + 1))
            }
        }
    }
}

struct Wordmark: View {
    var size: CGFloat = 78
    var phase: Double = 1

    var body: some View {
        HStack(alignment: .center, spacing: size * 0.06) {
            SwooshFan(facesRight: false, count: 2, height: size * 1.25, phase: phase)
            letters
            SwooshFan(facesRight: true, count: 3, height: size * 1.1, phase: phase)
                .offset(y: size * 0.32)
        }
    }

    private var letters: some View {
        VStack(alignment: .leading, spacing: -size * 0.28) {
            Text("SPIN")
                .font(.display(size))
                .foregroundStyle(LinearGradient(colors: [.blueLift, .azure, .blueDeep], startPoint: .top, endPoint: .bottom))
                .shadow(color: Color.azure.opacity(0.6), radius: 16)
            Text("AUBA")
                .font(.display(size))
                .foregroundStyle(Color.snow)
                .shadow(color: Color.blueDeep.opacity(0.9), radius: 0, x: -3, y: 3)
                .padding(.leading, size * 0.42)
        }
        .slanted(0.2)
        .rotationEffect(.degrees(-5))
    }
}
