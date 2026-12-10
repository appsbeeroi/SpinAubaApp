import SwiftUI

struct LaneNodeSheet: View {
    @ObservedObject var viewModel: LaneViewModel

    var body: some View {
        if let node = viewModel.node {
            StudioSheet(kicker: "Step \(node.index + 1) · \(node.item.line.title)", title: node.item.title, onClose: { viewModel.closeNode() }) {
                VStack(alignment: .leading, spacing: 16) {
                    BlockRibbon(blocks: node.item.blocks, height: 70)
                    HStack(spacing: 12) {
                        StarRow(stars: node.stars, size: 24)
                        Text(viewModel.bestText(node))
                            .font(.studio(15, .semibold))
                            .foregroundStyle(Color.mist)
                            .wraps()
                    }
                    Text(node.item.note)
                        .font(.studio(15))
                        .foregroundStyle(Color.mist)
                        .wraps()
                    if node.isUnlocked {
                        GlowButton(title: node.stars > 0 ? "Ride it again" : "Ride this step", icon: .tabFloorFill) {
                            viewModel.start(node)
                        }
                    } else {
                        HStack(spacing: 12) {
                            Image(.iconLock)
                                .renderingMode(.template)
                                .resizable()
                                .frame(width: 20, height: 20)
                                .foregroundStyle(Color.blueLift)
                            Text(viewModel.lockText(node))
                                .font(.studio(15, .semibold))
                                .foregroundStyle(Color.snow)
                                .wraps()
                        }
                        .glassPanel(radius: 20, padding: 16)
                    }
                }
            }
        } else {
            Color.ink.ignoresSafeArea()
        }
    }
}

struct LaneGoalEditor: View {
    @ObservedObject var viewModel: LaneViewModel

    var body: some View {
        StudioSheet(kicker: "Until your night", title: "Season goal", onClose: { viewModel.showsGoalEditor = false }) {
            VStack(alignment: .leading, spacing: 16) {
                SectionLabel(title: "Count")
                HStack(spacing: 8) {
                    ForEach(SeasonGoalKind.allCases) { kind in
                        ChoiceChip(title: kind.title, isOn: viewModel.draftKind == kind) {
                            viewModel.selectDraftKind(kind)
                        }
                    }
                }
                NumberDial(title: "Target", value: $viewModel.draftTarget, range: viewModel.draftKind.range, step: viewModel.draftKind.step, unit: viewModel.draftKind.unit)
                Text("Progress counts rides from the day the season started until your night.")
                    .font(.studio(14))
                    .foregroundStyle(Color.dusk)
                    .wraps()
                GlowButton(title: "Save goal") {
                    viewModel.saveGoal(restart: false)
                }
                GhostButton(title: "Save and restart the season today", tint: .blueLift) {
                    viewModel.saveGoal(restart: true)
                }
            }
        }
    }
}

struct LaneTaskEditor: View {
    @ObservedObject var viewModel: LaneViewModel

    var body: some View {
        StudioSheet(kicker: "Your own challenge", title: viewModel.taskEditorTitle, onClose: { viewModel.showsTaskEditor = false }) {
            VStack(alignment: .leading, spacing: 16) {
                StudioField(title: "Quest", text: $viewModel.draftTask, prompt: "Three rides of Twin Hill", axis: .vertical)
                GlowButton(title: "Save quest", isEnabled: viewModel.canSaveTask) {
                    viewModel.saveTask()
                }
                if viewModel.editingTaskId != nil {
                    GhostButton(title: "Remove quest", tint: .hot) {
                        viewModel.requestDeleteTask()
                    }
                }
            }
        }
    }
}
