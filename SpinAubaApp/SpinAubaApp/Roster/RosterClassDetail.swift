import SwiftUI

struct RosterClassDetail: View {
    @ObservedObject var viewModel: RosterViewModel

    var body: some View {
        if let item = viewModel.detail {
            StudioSheet(kicker: item.line.title + (item.isBundled ? " · Studio class" : " · Your class"), title: item.title, onClose: { viewModel.closeDetail() }) {
                VStack(alignment: .leading, spacing: 18) {
                    overview(item)
                    primaryActions(item)
                    blocks(item)
                    tools(item)
                }
            }
        } else {
            Color.ink.ignoresSafeArea()
        }
    }

    private func overview(_ item: StudioClass) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            BlockRibbon(blocks: item.blocks, height: 80)
            HStack(spacing: 10) {
                fact("Blocks", "\(item.blocks.count)")
                fact("Time", StudioFormat.clock(item.totalSeconds))
                fact("Rides", "\(viewModel.runCount(for: item))")
            }
            HStack(spacing: 10) {
                StarRow(stars: viewModel.stars(for: item), size: 20)
                Text(viewModel.bestText(for: item))
                    .font(.studio(14, .semibold))
                    .foregroundStyle(Color.mist)
                    .wraps()
            }
            if !item.note.isEmpty {
                Text(item.note)
                    .font(.studio(15))
                    .foregroundStyle(Color.mist)
                    .wraps()
            }
        }
        .glassPanel()
    }

    private func fact(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.studio(10, .bold))
                .tracking(1.4)
                .foregroundStyle(Color.dusk)
            Text(value)
                .font(.display(26, .heavy))
                .foregroundStyle(Color.snow)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.night.opacity(0.5)))
    }

    private func primaryActions(_ item: StudioClass) -> some View {
        VStack(spacing: 10) {
            GlowButton(title: "Ride now", icon: .tabFloorFill) {
                viewModel.ride(item)
            }
            GhostButton(title: viewModel.isTonight(item) ? "Set for tonight already" : "Set for tonight", tint: viewModel.isTonight(item) ? .zone : .snow, icon: .iconMoon) {
                viewModel.setTonight(item)
            }
        }
    }

    private func blocks(_ item: StudioClass) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "Blocks", detail: StudioFormat.minutes(item.totalSeconds))
            ForEach(Array(item.blocks.enumerated()), id: \.element.id) { index, block in
                HStack(spacing: 12) {
                    Text("\(index + 1)")
                        .font(.display(20, .heavy))
                        .foregroundStyle(block.isHill ? Color.night : Color.snow)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(block.isHill ? AnyShapeStyle(Color.blueLift) : AnyShapeStyle(Color.glass)))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(block.isHill ? "\(block.name) · Hill" : block.name)
                            .font(.studio(16, .bold))
                            .foregroundStyle(Color.snow)
                            .wraps()
                        Text("\(block.targetRpm) RPM · band \(block.rpmBand.lowerBound)–\(block.rpmBand.upperBound)")
                            .font(.studio(14))
                            .foregroundStyle(Color.dusk)
                            .wraps()
                    }
                    Spacer(minLength: 8)
                    Text(StudioFormat.clock(block.durationSec))
                        .font(.display(20, .heavy))
                        .foregroundStyle(Color.mist)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.night.opacity(0.45)))
            }
        }
    }

    private func tools(_ item: StudioClass) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "Manage")
            HStack(spacing: 10) {
                GhostButton(title: item.isFavorite ? "Unstar" : "Favorite", icon: .iconSpark) {
                    viewModel.toggleFavorite(item)
                }
                GhostButton(title: "Copy", icon: .iconSnowflake) {
                    viewModel.duplicate(item)
                }
            }
            if item.isBundled {
                Text("Studio classes are locked. Copy one to change blocks, bands or order.")
                    .font(.studio(14))
                    .foregroundStyle(Color.dusk)
                    .wraps()
            } else {
                HStack(spacing: 10) {
                    GhostButton(title: "Edit blocks", tint: .blueLift) {
                        viewModel.edit(item)
                    }
                    GhostButton(title: item.isArchived ? "Restore" : "Archive", tint: .mist) {
                        viewModel.toggleArchive(item)
                    }
                }
                GhostButton(title: "Delete class", tint: .hot) {
                    viewModel.requestDelete(item)
                }
            }
        }
    }
}
