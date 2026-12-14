import SwiftUI

struct LogView: View {
    @ObservedObject var viewModel: LogViewModel
    @Environment(\.studioTight) private var tight

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                content
            }
            .scrollIndicators(.hidden)
        }
        .sheet(isPresented: detailBinding) {
            LogRunDetail(viewModel: viewModel)
                .studioSheetStyle()
        }
        .sheet(isPresented: $viewModel.showsManual) {
            LogManualEntry(viewModel: viewModel)
                .studioSheetStyle()
        }
        .sheet(isPresented: $viewModel.showsCompare) {
            LogCompareView(viewModel: viewModel)
                .studioSheetStyle()
        }
    }

    private var detailBinding: Binding<Bool> {
        Binding(get: { viewModel.detailId != nil }, set: { if !$0 { viewModel.closeDetail() } })
    }

    private var header: some View {
        ScreenHeader(kicker: viewModel.summary, title: "Log") {
            HStack(spacing: 8) {
                RoundIconButton(systemName: viewModel.isEditing ? "checkmark" : "pencil", size: 44, tint: viewModel.isEditing ? .zone : .snow) {
                    viewModel.toggleEditing()
                }
                Button {
                    Haptics.tap()
                    viewModel.openManual()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundStyle(Color.snow)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(LinearGradient.iris).shadow(color: Color.azure.opacity(0.6), radius: 10, y: 4))
                }
                .buttonStyle(PressableStyle(scale: 0.88))
            }
            .padding(.bottom, 6)
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 18) {
            month
            filters
            compareBar
            if viewModel.isEditing {
                Text("Edit mode. Tap a ride to delete it.")
                    .font(.studio(14, .semibold))
                    .foregroundStyle(Color.hot)
                    .wraps()
            }
            entries
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 130)
    }

    private var month: some View {
        VStack(spacing: 12) {
            HStack {
                Text(viewModel.monthTitle)
                    .font(.display(24, .heavy))
                    .foregroundStyle(Color.snow)
                Spacer()
                RoundIconButton(systemName: "chevron.left", size: 34) {
                    viewModel.shiftMonth(-1)
                }
                RoundIconButton(systemName: "chevron.right", size: 34, tint: viewModel.canGoForward ? .snow : .dusk) {
                    viewModel.shiftMonth(1)
                }
            }
            comb
            if let selected = viewModel.selectedDayText {
                HStack {
                    Text(selected)
                        .font(.studio(14, .semibold))
                        .foregroundStyle(Color.blueLift)
                        .wraps()
                    Spacer()
                    Button {
                        Haptics.tap()
                        viewModel.clearDay()
                    } label: {
                        Text("Show all days")
                            .font(.studio(14, .bold))
                            .foregroundStyle(Color.mist)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
        .glassPanel(radius: 28)
    }

    private var comb: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
        return LazyVGrid(columns: columns, spacing: 6) {
            ForEach(Array(viewModel.weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.studio(11, .bold))
                    .foregroundStyle(Color.dusk)
            }
            ForEach(0..<viewModel.leadingBlanks, id: \.self) { _ in
                Color.clear.frame(height: tight ? 28 : 34)
            }
            ForEach(viewModel.days) { cell in
                dayCell(cell)
            }
        }
    }

    private func dayCell(_ cell: LogViewModel.DayCell) -> some View {
        Button {
            viewModel.toggleDay(cell)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(cell.rideCount > 0 ? AnyShapeStyle(LinearGradient.iris) : AnyShapeStyle(Color.white.opacity(cell.isFuture ? 0.02 : 0.05)))
                    .opacity(cell.rideCount > 0 ? min(0.55 + Double(cell.rideCount) * 0.2, 1) : 1)
                if cell.isToday {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.snow, lineWidth: 1.5)
                }
                if cell.isSelected {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.zone, lineWidth: 2)
                }
                Text("\(cell.number)")
                    .font(.studio(13, .bold))
                    .foregroundStyle(cell.isFuture ? Color.dusk.opacity(0.5) : Color.snow)
            }
            .frame(height: tight ? 28 : 34)
        }
        .buttonStyle(PressableStyle(scale: 0.9))
        .disabled(cell.isFuture)
    }

    private var filters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(LogViewModel.Filter.allCases) { item in
                    ChoiceChip(title: item.title, isOn: viewModel.filter == item) {
                        viewModel.setFilter(item)
                    }
                }
                ChoiceChip(title: viewModel.showsCompareTray ? "Comparing" : "Compare", isOn: viewModel.showsCompareTray, tint: .zone) {
                    viewModel.toggleCompareTray()
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    @ViewBuilder
    private var compareBar: some View {
        if viewModel.showsCompareTray {
            HStack(spacing: 10) {
                Image(.iconSpark)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 18, height: 18)
                    .foregroundStyle(Color.zone)
                Text(viewModel.compareHint)
                    .font(.studio(15, .semibold))
                    .foregroundStyle(Color.snow)
                    .wraps()
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.zone.opacity(0.14)))
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    @ViewBuilder
    private var entries: some View {
        let list = viewModel.entries
        if list.isEmpty {
            VStack(spacing: 12) {
                Image(.starEmpty)
                    .resizable()
                    .frame(width: 44, height: 44)
                Text(viewModel.emptyText)
                    .font(.studio(16, .semibold))
                    .foregroundStyle(Color.mist)
                    .multilineTextAlignment(.center)
                    .wraps()
                GhostButton(title: "Add a ride by hand", tint: .blueLift) {
                    viewModel.openManual()
                }
            }
            .frame(maxWidth: .infinity)
            .glassPanel()
        } else {
            VStack(spacing: 10) {
                ForEach(list) { run in
                    entry(run)
                }
            }
        }
    }

    private func entry(_ run: StudioRun) -> some View {
        Button {
            viewModel.tap(run)
        } label: {
            HStack(spacing: 14) {
                notches(run.stars)
                VStack(alignment: .leading, spacing: 4) {
                    Text(run.classTitle)
                        .font(.display(24, .heavy))
                        .foregroundStyle(Color.snow)
                        .multilineTextAlignment(.leading)
                        .wraps()
                    Text(viewModel.dateText(run))
                        .font(.studio(13, .semibold))
                        .foregroundStyle(Color.dusk)
                        .wraps()
                    tagRow(viewModel.tags(run))
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(StudioFormat.percent(run.greenScore))
                        .font(.display(34))
                        .foregroundStyle(run.greenScore >= 0.85 ? Color.zone : Color.snow)
                    Text("IN BAND")
                        .font(.studio(10, .bold))
                        .tracking(1.4)
                        .foregroundStyle(Color.dusk)
                }
                if viewModel.isEditing {
                    Image(systemName: "trash")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.hot)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(16)
            .background {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.ink.opacity(0.85))
                    .overlay {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(entryStroke(run), lineWidth: viewModel.isCompared(run) ? 2 : 1)
                    }
            }
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: viewModel.isEditing)
    }

    private func entryStroke(_ run: StudioRun) -> Color {
        if viewModel.isCompared(run) { return .zone }
        if run.isBest { return .blueLift.opacity(0.6) }
        return .hairline
    }

    private func notches(_ stars: Int) -> some View {
        VStack(spacing: 4) {
            ForEach((0..<3).reversed(), id: \.self) { index in
                Capsule()
                    .fill(index < stars ? AnyShapeStyle(LinearGradient.iris) : AnyShapeStyle(Color.low))
                    .frame(width: 6, height: 14)
                    .shadow(color: index < stars ? Color.azure.opacity(0.7) : .clear, radius: 4)
            }
        }
    }

    private func tagRow(_ tags: [String]) -> some View {
        HStack(spacing: 6) {
            ForEach(tags, id: \.self) { tag in
                Text(tag)
                    .font(.studio(11, .bold))
                    .foregroundStyle(tag == "Best" ? Color.night : Color.mist)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(tag == "Best" ? AnyShapeStyle(Color.blueLift) : AnyShapeStyle(Color.glass)))
            }
        }
    }
}
