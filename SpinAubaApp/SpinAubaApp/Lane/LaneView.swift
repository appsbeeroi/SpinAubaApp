import SwiftUI

struct LaneView: View {
    @ObservedObject var viewModel: LaneViewModel

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                content
            }
            .scrollIndicators(.hidden)
        }
        .sheet(isPresented: nodeBinding) {
            LaneNodeSheet(viewModel: viewModel)
                .presentationDetents([.medium, .large])
                .studioSheetStyle()
        }
        .sheet(isPresented: $viewModel.showsGoalEditor) {
            LaneGoalEditor(viewModel: viewModel)
                .studioSheetStyle()
        }
        .sheet(isPresented: $viewModel.showsTaskEditor) {
            LaneTaskEditor(viewModel: viewModel)
                .presentationDetents([.medium])
                .studioSheetStyle()
        }
    }

    private var nodeBinding: Binding<Bool> {
        Binding(get: { viewModel.nodeId != nil }, set: { if !$0 { viewModel.closeNode() } })
    }

    private var header: some View {
        ScreenHeader(kicker: viewModel.kicker, title: "Lane")
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 20) {
            season
            thread
            ladder
            quests
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 130)
    }

    private var season: some View {
        HStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: viewModel.goalProgress)
                    .stroke(LinearGradient(colors: [.blueDeep, .azure, .blueLift], startPoint: .top, endPoint: .bottom), style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: Color.azure.opacity(0.6), radius: 8)
                    .animation(.spring(response: 0.8, dampingFraction: 0.8), value: viewModel.goalProgress)
                VStack(spacing: 0) {
                    Text(StudioFormat.percent(viewModel.goalProgress))
                        .font(.display(30))
                        .foregroundStyle(Color.snow)
                    Text("\(viewModel.daysLeft) NIGHTS")
                        .font(.studio(10, .bold))
                        .tracking(1.2)
                        .foregroundStyle(Color.dusk)
                }
            }
            .frame(width: 112, height: 112)
            VStack(alignment: .leading, spacing: 6) {
                Text("SEASON GOAL · \(viewModel.goal.kind.title.uppercased())")
                    .font(.studio(11, .bold))
                    .tracking(1.6)
                    .foregroundStyle(Color.blueLift)
                    .wraps()
                Text(viewModel.goalText)
                    .font(.display(24, .heavy))
                    .foregroundStyle(Color.snow)
                    .wraps()
                Text(viewModel.paceText)
                    .font(.studio(14))
                    .foregroundStyle(Color.mist)
                    .wraps()
                ChoiceChip(title: "Change goal", isOn: false) {
                    viewModel.openGoalEditor()
                }
                .padding(.top, 4)
            }
            Spacer(minLength: 0)
        }
        .glassPanel(radius: 30)
    }

    private var thread: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(viewModel.streak)")
                    .font(.display(44))
                    .foregroundStyle(Color.snow)
                VStack(alignment: .leading, spacing: 0) {
                    Text("NIGHT THREAD")
                        .font(.studio(11, .bold))
                        .tracking(1.6)
                        .foregroundStyle(Color.blueLift)
                    Text("nights in a row")
                        .font(.studio(14))
                        .foregroundStyle(Color.mist)
                }
                Spacer()
                HStack(spacing: 4) {
                    ForEach(0..<viewModel.passLimit, id: \.self) { index in
                        Image(.frostPassBadge)
                            .resizable()
                            .frame(width: 22, height: 22)
                            .opacity(index < viewModel.passesLeft ? 1 : 0.22)
                            .saturation(index < viewModel.passesLeft ? 1 : 0)
                    }
                }
            }
            beads
            HStack {
                Text(viewModel.threadHint)
                    .font(.studio(13))
                    .foregroundStyle(viewModel.movingFrost == nil ? Color.dusk : Color.blueLift)
                    .wraps()
                Spacer(minLength: 0)
                if viewModel.movingFrost != nil {
                    Button {
                        Haptics.tap()
                        viewModel.cancelMove()
                    } label: {
                        Text("Cancel")
                            .font(.studio(14, .bold))
                            .foregroundStyle(Color.hot)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
        .glassPanel(radius: 28)
    }

    private var beads: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
        return LazyVGrid(columns: columns, spacing: 10) {
            ForEach(viewModel.beads) { bead in
                Button {
                    viewModel.tapBead(bead)
                } label: {
                    VStack(spacing: 4) {
                        beadView(bead)
                            .frame(width: 34, height: 34)
                        Text(bead.label)
                            .font(.studio(11, .semibold))
                            .foregroundStyle(Color.dusk)
                    }
                }
                .buttonStyle(PressableStyle(scale: 0.85))
            }
        }
    }

    @ViewBuilder
    private func beadView(_ bead: LaneViewModel.Bead) -> some View {
        switch bead.state {
        case .ride:
            Circle()
                .fill(LinearGradient.iris)
                .overlay(Image(.iconSpark).renderingMode(.template).resizable().padding(9).foregroundStyle(Color.snow))
                .shadow(color: Color.azure.opacity(0.7), radius: 6)
        case .frost:
            Image(.frostPassBadge)
                .resizable()
                .scaleEffect(bead.isMoving ? 1.15 : 1)
                .opacity(bead.isMoving ? 0.6 : 1)
                .animation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true), value: bead.isMoving)
        case .today:
            Circle()
                .strokeBorder(Color.snow, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
        case .empty:
            Circle()
                .fill(Color.white.opacity(0.06))
                .overlay(Circle().strokeBorder(Color.hairline, lineWidth: 1))
        }
    }

    private var ladder: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(title: "The lane", detail: viewModel.ladderSummary)
            LaneLadder(nodes: viewModel.nodes) { node in
                viewModel.openNode(node)
            }
        }
    }

    private var quests: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionLabel(title: "Side quests")
                RoundIconButton(systemName: "plus", size: 34) {
                    viewModel.newTask()
                }
            }
            if viewModel.tasks.isEmpty {
                Text("Write your own small challenge. Three rides of Twin Hill, a week without skipping, a full Midnight Hold.")
                    .font(.studio(14))
                    .foregroundStyle(Color.dusk)
                    .wraps()
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Color.hairline, style: StrokeStyle(lineWidth: 1, dash: [6, 6]))
                    }
            }
            ForEach(viewModel.tasks) { task in
                questRow(task)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: viewModel.tasks)
    }

    private func questRow(_ task: SideTask) -> some View {
        HStack(spacing: 12) {
            Button {
                viewModel.toggleTask(task)
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(task.isDone ? AnyShapeStyle(Color.zone) : AnyShapeStyle(Color.glass))
                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.hairline, lineWidth: 1))
                    if task.isDone {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(Color.night)
                    }
                }
                .frame(width: 28, height: 28)
            }
            .buttonStyle(PressableStyle(scale: 0.85))
            Button {
                Haptics.tap()
                viewModel.editTask(task)
            } label: {
                Text(task.text)
                    .font(.studio(16, .semibold))
                    .foregroundStyle(task.isDone ? Color.dusk : Color.snow)
                    .strikethrough(task.isDone, color: Color.dusk)
                    .multilineTextAlignment(.leading)
                    .wraps()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(PressableStyle(scale: 0.98))
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.ink.opacity(0.8)))
    }
}

struct LaneLadder: View {
    let nodes: [LaneViewModel.Node]
    let onTap: (LaneViewModel.Node) -> Void

    private let rowHeight: CGFloat = 112

    var body: some View {
        GeometryReader { proxy in
            let points = positions(width: proxy.size.width)
            ZStack(alignment: .topLeading) {
                thread(points: points, lit: false)
                    .stroke(Color.white.opacity(0.1), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                thread(points: Array(points.prefix(litCount + 1)), lit: true)
                    .stroke(LinearGradient(colors: [.blueDeep, .azure, .blueLift], startPoint: .top, endPoint: .bottom), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .shadow(color: Color.azure.opacity(0.6), radius: 8)
                ForEach(Array(nodes.enumerated()), id: \.element.id) { index, node in
                    nodeView(node)
                        .position(points[index])
                }
            }
        }
        .frame(height: rowHeight * CGFloat(max(nodes.count, 1)))
    }

    private var litCount: Int {
        max(nodes.lastIndex { $0.stars > 0 } ?? -1, 0)
    }

    private func positions(width: CGFloat) -> [CGPoint] {
        nodes.indices.map { index in
            let phase = sin(Double(index) * 1.15)
            let x = width / 2 + CGFloat(phase) * width * 0.28
            return CGPoint(x: x, y: rowHeight * (CGFloat(index) + 0.5))
        }
    }

    private func thread(points: [CGPoint], lit: Bool) -> Path {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: first)
            for index in points.indices.dropFirst() {
                let prev = points[index - 1]
                let next = points[index]
                let mid = (prev.y + next.y) / 2
                path.addCurve(to: next, control1: CGPoint(x: prev.x, y: mid), control2: CGPoint(x: next.x, y: mid))
            }
        }
    }

    private func nodeView(_ node: LaneViewModel.Node) -> some View {
        Button {
            onTap(node)
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(node.isUnlocked ? (node.stars > 0 ? AnyShapeStyle(LinearGradient.iris) : AnyShapeStyle(Color.inkRaised)) : AnyShapeStyle(Color.ink))
                        .overlay(Circle().strokeBorder(node.isNext ? Color.snow : Color.hairline, lineWidth: node.isNext ? 2 : 1))
                        .shadow(color: node.stars > 0 ? Color.azure.opacity(0.7) : .clear, radius: 12)
                    if node.isUnlocked {
                        Image(node.item.hasHills ? .tabLaneFill : .tabFloorFill)
                            .renderingMode(.template)
                            .resizable()
                            .frame(width: 26, height: 26)
                            .foregroundStyle(Color.snow)
                    } else {
                        Image(.iconLock)
                            .renderingMode(.template)
                            .resizable()
                            .frame(width: 20, height: 20)
                            .foregroundStyle(Color.dusk)
                    }
                }
                .frame(width: 62, height: 62)
                .modifier(NextPulse(active: node.isNext))
                Text(node.item.title)
                    .font(.display(17, .heavy))
                    .foregroundStyle(node.isUnlocked ? Color.snow : Color.dusk)
                    .multilineTextAlignment(.center)
                    .wraps()
                    .frame(width: 130)
                StarRow(stars: node.stars, size: 13, spacing: 2)
            }
        }
        .buttonStyle(PressableStyle(scale: 0.92))
    }
}

private struct NextPulse: ViewModifier {
    let active: Bool
    @State private var on = false

    func body(content: Content) -> some View {
        content
            .background {
                if active {
                    Circle()
                        .stroke(Color.blueLift.opacity(on ? 0 : 0.8), lineWidth: 2)
                        .scaleEffect(on ? 1.6 : 1)
                        .animation(.easeOut(duration: 1.6).repeatForever(autoreverses: false), value: on)
                        .onAppear { on = true }
                }
            }
    }
}
