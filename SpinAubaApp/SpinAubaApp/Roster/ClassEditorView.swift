import SwiftUI

struct ClassEditorView: View {
    @ObservedObject var editor: ClassEditorViewModel

    var body: some View {
        StudioSheet(kicker: editor.totalText, title: editor.heading, onClose: { editor.cancel() }) {
            VStack(alignment: .leading, spacing: 18) {
                details
                preview
                blockList
                if let error = editor.error {
                    Text(error)
                        .font(.studio(14, .semibold))
                        .foregroundStyle(Color.hot)
                        .wraps()
                }
                GlowButton(title: "Save class", icon: .iconSpark) {
                    editor.save()
                }
            }
        }
        .sheet(isPresented: $editor.showsBlockEditor) {
            BlockEditorSheet(editor: editor)
                .studioSheetStyle()
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 14) {
            StudioField(title: "Title", text: $editor.title, prompt: "Frost Ladder")
            VStack(alignment: .leading, spacing: 6) {
                Text("LINE")
                    .font(.studio(11, .bold))
                    .tracking(1.8)
                    .foregroundStyle(Color.dusk)
                HStack(spacing: 8) {
                    ForEach(ClassLine.allCases) { line in
                        ChoiceChip(title: line.title, isOn: editor.line == line) {
                            editor.setLine(line)
                        }
                    }
                }
            }
            StudioField(title: "Note", text: $editor.note, prompt: "What this class is for", axis: .vertical)
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "Ribbon", detail: "Tap a piece to edit")
            BlockRibbon(blocks: editor.blocks, height: 70) { index in
                editor.editBlock(index)
            }
        }
        .glassPanel()
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: editor.blocks)
    }

    private var blockList: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "Blocks")
            ForEach(Array(editor.blocks.enumerated()), id: \.element.id) { index, block in
                row(index: index, block: block)
                    .transition(.scale(scale: 0.95).combined(with: .opacity))
            }
            Button {
                Haptics.tap()
                editor.addBlock()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "plus")
                        .font(.system(size: 15, weight: .heavy))
                    Text("Add block")
                        .font(.studio(16, .bold))
                }
                .foregroundStyle(Color.blueLift)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.blueLift.opacity(0.5), style: StrokeStyle(lineWidth: 1.2, dash: [6, 5]))
                }
            }
            .buttonStyle(PressableStyle(scale: 0.98))
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: editor.blocks)
    }

    private func row(index: Int, block: ZoneBlock) -> some View {
        HStack(spacing: 10) {
            VStack(spacing: 4) {
                orderButton("chevron.up", enabled: index > 0) { editor.move(index, by: -1) }
                orderButton("chevron.down", enabled: index < editor.blocks.count - 1) { editor.move(index, by: 1) }
            }
            Button {
                Haptics.tap()
                editor.editBlock(index)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(block.isHill ? "\(block.name) · Hill" : block.name)
                        .font(.studio(16, .bold))
                        .foregroundStyle(Color.snow)
                        .multilineTextAlignment(.leading)
                        .wraps()
                    Text(editor.blockLine(block))
                        .font(.studio(13))
                        .foregroundStyle(Color.dusk)
                        .multilineTextAlignment(.leading)
                        .wraps()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.98))
            RoundIconButton(systemName: "trash", size: 36, tint: .hot) {
                editor.removeBlock(index)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.night.opacity(0.5)))
    }

    private func orderButton(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(enabled ? Color.snow : Color.dusk.opacity(0.4))
                .frame(width: 30, height: 24)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.glass))
        }
        .buttonStyle(PressableStyle(scale: 0.85))
        .disabled(!enabled)
    }
}

struct BlockEditorSheet: View {
    @ObservedObject var editor: ClassEditorViewModel

    var body: some View {
        StudioSheet(kicker: "Zone block", title: editor.editingTitle, onClose: { editor.showsBlockEditor = false }) {
            VStack(alignment: .leading, spacing: 14) {
                StudioField(title: "Segment name", text: $editor.draftName, prompt: "Climb")
                NumberDial(title: "Target", value: $editor.draftTarget, range: 40...140, unit: "RPM")
                NumberDial(title: "Band low", value: $editor.draftLow, range: 30...140, unit: "RPM")
                NumberDial(title: "Band high", value: $editor.draftHigh, range: 40...150, unit: "RPM")
                NumberDial(title: "Duration", value: $editor.draftDuration, range: 10...900, step: 5, unit: "sec")
                FrostToggle(title: "Hill block", detail: "Taller on the ribbon. Lower cadence, more resistance.", isOn: $editor.draftHill)
                    .padding(.vertical, 4)
                if let error = editor.draftError {
                    Text(error)
                        .font(.studio(14, .semibold))
                        .foregroundStyle(Color.hot)
                        .wraps()
                }
                GlowButton(title: "Save block") {
                    editor.saveBlock()
                }
                if editor.isEditingExisting, let index = editor.editingIndex {
                    GhostButton(title: "Twin hill · add a second hill after it", tint: .blueLift, icon: .tabLaneFill) {
                        editor.twinHill(index)
                    }
                    GhostButton(title: "Remove block", tint: .hot) {
                        editor.removeBlock(index)
                    }
                }
            }
        }
    }
}
