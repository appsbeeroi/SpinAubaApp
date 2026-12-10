import SwiftUI

struct BlockRibbon: View {
    let blocks: [ZoneBlock]
    var height: CGFloat = 56
    var activeIndex: Int? = nil
    var progress: Double = 0
    var scores: [Double]? = nil
    var onTap: ((Int) -> Void)? = nil

    var body: some View {
        GeometryReader { proxy in
            let total = max(blocks.reduce(0) { $0 + $1.durationSec }, 1)
            let spacing: CGFloat = 3
            let usable = proxy.size.width - spacing * CGFloat(max(blocks.count - 1, 0))
            HStack(alignment: .bottom, spacing: spacing) {
                ForEach(Array(blocks.enumerated()), id: \.offset) { index, block in
                    segment(index: index, block: block)
                        .frame(width: max(usable * CGFloat(block.durationSec) / CGFloat(total), 4))
                        .frame(height: segmentHeight(block))
                        .contentShape(Rectangle())
                        .onTapGesture {
                            onTap?(index)
                        }
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: height)
    }

    private func segmentHeight(_ block: ZoneBlock) -> CGFloat {
        if block.isHill {
            return height
        }
        let normalized = (Double(block.targetRpm) - 60) / 55
        return height * CGFloat(0.38 + min(max(normalized, 0), 1) * 0.42)
    }

    private func segment(index: Int, block: ZoneBlock) -> some View {
        let isActive = activeIndex == index
        let isDone = (activeIndex ?? -1) > index
        let score = scores.flatMap { index < $0.count ? $0[index] : nil }
        return RoundedRectangle(cornerRadius: 5, style: .continuous)
            .fill(fill(block: block, isActive: isActive, isDone: isDone, score: score))
            .overlay(alignment: .leading) {
                if isActive {
                    GeometryReader { proxy in
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(Color.white.opacity(0.35))
                            .frame(width: proxy.size.width * CGFloat(min(max(progress, 0), 1)))
                    }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(Color.white.opacity(isActive ? 0.6 : 0.12), lineWidth: 1)
            }
            .shadow(color: isActive ? Color.azure.opacity(0.6) : .clear, radius: 8)
    }

    private func fill(block: ZoneBlock, isActive: Bool, isDone: Bool, score: Double?) -> AnyShapeStyle {
        if let score {
            let color: Color = score >= 0.85 ? .zone : (score >= 0.6 ? .azure : (score >= 0.35 ? .blueDeep : .low))
            return AnyShapeStyle(color.opacity(0.9))
        }
        if isActive {
            return AnyShapeStyle(LinearGradient.iris)
        }
        if isDone {
            return AnyShapeStyle(Color.blueDeep.opacity(0.55))
        }
        if block.isHill {
            return AnyShapeStyle(LinearGradient(colors: [.blueLift.opacity(0.7), .azure.opacity(0.45)], startPoint: .top, endPoint: .bottom))
        }
        return AnyShapeStyle(LinearGradient(colors: [.azure.opacity(0.55), .blueDeep.opacity(0.35)], startPoint: .top, endPoint: .bottom))
    }
}

struct StarRow: View {
    let stars: Int
    var size: CGFloat = 18
    var spacing: CGFloat = 3

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(0..<3, id: \.self) { index in
                Image(index < stars ? .starFull : .starEmpty)
                    .resizable()
                    .scaledToFit()
                    .frame(width: size, height: size)
            }
        }
    }
}
