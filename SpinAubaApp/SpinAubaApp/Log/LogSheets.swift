import SwiftUI

struct LogRunDetail: View {
    @ObservedObject var viewModel: LogViewModel

    var body: some View {
        if let run = viewModel.detail {
            StudioSheet(kicker: StudioFormat.longDay(run.finishedAt), title: run.classTitle, onClose: { viewModel.closeDetail() }) {
                VStack(alignment: .leading, spacing: 18) {
                    score(run)
                    blocks(run)
                    edit
                    actions(run)
                }
            }
        } else {
            Color.ink.ignoresSafeArea()
        }
    }

    private func score(_ run: StudioRun) -> some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(StudioFormat.percent(run.greenScore))
                    .font(.display(72))
                    .foregroundStyle(Color.snow)
                    .slanted(0.1)
                Text("in the green band")
                    .font(.studio(14, .semibold))
                    .foregroundStyle(Color.mist)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 8) {
                StarRow(stars: run.stars, size: 26)
                Text(StudioFormat.minutes(run.totalSec) + " ride")
                    .font(.studio(14, .semibold))
                    .foregroundStyle(Color.dusk)
                if run.bandShift != 0 {
                    Text(run.bandShift > 0 ? "Band +\(run.bandShift)" : "Band \(run.bandShift)")
                        .font(.studio(13, .bold))
                        .foregroundStyle(Color.zone)
                }
                if run.isManual {
                    Text("Added by hand")
                        .font(.studio(13, .bold))
                        .foregroundStyle(Color.blueLift)
                }
            }
        }
        .glassPanel()
    }

    private func blocks(_ run: StudioRun) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "Block by block")
            BlockRibbon(blocks: viewModel.blocks(for: run), height: 60, scores: run.blockScores)
        }
    }

    private var edit: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(title: "Legs")
            HStack(spacing: 8) {
                ForEach(LegFeel.allCases) { feel in
                    ChoiceChip(title: feel.title, isOn: viewModel.draftLegs == feel) {
                        viewModel.selectDraftLegs(feel)
                    }
                }
            }
            StudioField(title: "Note", text: $viewModel.draftNote, prompt: "Add a note", axis: .vertical)
        }
    }

    private func actions(_ run: StudioRun) -> some View {
        VStack(spacing: 10) {
            GlowButton(title: "Save changes") {
                viewModel.saveDetail()
            }
            GhostButton(title: run.isBest ? "Personal best for this class" : "Mark as personal best", tint: run.isBest ? .zone : .blueLift, icon: .iconSpark) {
                viewModel.requestBest(run)
            }
            GhostButton(title: "Delete ride", tint: .hot) {
                viewModel.requestDelete(run)
            }
        }
    }
}

struct LogManualEntry: View {
    @ObservedObject var viewModel: LogViewModel

    var body: some View {
        StudioSheet(kicker: "Rode a real bike", title: "Add a ride", onClose: { viewModel.showsManual = false }) {
            VStack(alignment: .leading, spacing: 16) {
                classPicker
                NumberDial(title: "Days ago", value: $viewModel.manualDaysAgo, range: 0...60, unit: viewModel.manualDaysAgo == 1 ? "day" : "days")
                Text(viewModel.manualDateText)
                    .font(.studio(14, .semibold))
                    .foregroundStyle(Color.blueLift)
                    .wraps()
                NumberDial(title: "Time in the band", value: $viewModel.manualScore, range: 0...100, step: 5, unit: "%")
                HStack(spacing: 10) {
                    StarRow(stars: viewModel.manualStars, size: 22)
                    Text("Stars follow the rules in Bay")
                        .font(.studio(14))
                        .foregroundStyle(Color.dusk)
                        .wraps()
                }
                StudioField(title: "Note", text: $viewModel.manualNote, prompt: "Where and how", axis: .vertical)
                if let error = viewModel.manualError {
                    Text(error)
                        .font(.studio(14, .semibold))
                        .foregroundStyle(Color.hot)
                        .wraps()
                }
                GlowButton(title: "Add to Log", icon: .tabLogFill) {
                    viewModel.saveManual()
                }
            }
        }
    }

    private var classPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title: "Class", detail: viewModel.manualClassTitle)
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(viewModel.manualClasses) { item in
                        ChoiceChip(title: item.title, isOn: viewModel.manualClassId == item.id) {
                            viewModel.chooseManualClass(item)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
        }
    }
}

struct LogCompareView: View {
    @ObservedObject var viewModel: LogViewModel

    var body: some View {
        StudioSheet(kicker: "Side by side", title: "Compare", onClose: { viewModel.closeCompare() }) {
            let runs = viewModel.compareRuns
            if runs.count == 2 {
                VStack(spacing: 16) {
                    HStack(alignment: .top, spacing: 12) {
                        column(runs[0], rival: runs[1])
                        column(runs[1], rival: runs[0])
                    }
                    bars(runs[0], runs[1])
                }
            } else {
                Text("Pick two rides in the Log to compare them.")
                    .font(.studio(16))
                    .foregroundStyle(Color.mist)
                    .wraps()
            }
        }
    }

    private func column(_ run: StudioRun, rival: StudioRun) -> some View {
        let wins = run.greenScore >= rival.greenScore
        return VStack(alignment: .leading, spacing: 10) {
            Text(run.classTitle)
                .font(.display(22, .heavy))
                .foregroundStyle(Color.snow)
                .wraps()
            Text(StudioFormat.day(run.finishedAt))
                .font(.studio(13, .semibold))
                .foregroundStyle(Color.dusk)
                .wraps()
            Text(StudioFormat.percent(run.greenScore))
                .font(.display(48))
                .foregroundStyle(wins ? Color.zone : Color.snow)
            StarRow(stars: run.stars, size: 18)
            GhostButton(title: run.isBest ? "Best" : "Mark best", tint: run.isBest ? .zone : .blueLift) {
                viewModel.requestBest(run)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassPanel(radius: 24, tint: wins ? .zone : .azure, padding: 14)
    }

    private func bars(_ a: StudioRun, _ b: StudioRun) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(title: "In the band")
            bar(a.greenScore, color: .azure, label: StudioFormat.percent(a.greenScore))
            bar(b.greenScore, color: .blueLift, label: StudioFormat.percent(b.greenScore))
            SectionLabel(title: "Zone minutes")
            bar(a.zoneSeconds / max(max(a.zoneSeconds, b.zoneSeconds), 1), color: .azure, label: StudioFormat.minutes(Int(a.zoneSeconds)))
            bar(b.zoneSeconds / max(max(a.zoneSeconds, b.zoneSeconds), 1), color: .blueLift, label: StudioFormat.minutes(Int(b.zoneSeconds)))
        }
        .glassPanel()
    }

    private func bar(_ value: Double, color: Color, label: String) -> some View {
        HStack(spacing: 10) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.06))
                    Capsule().fill(color).frame(width: max(proxy.size.width * value, 8))
                }
            }
            .frame(height: 12)
            Text(label)
                .font(.studio(14, .bold))
                .foregroundStyle(Color.snow)
                .frame(minWidth: 56, alignment: .trailing)
        }
    }
}
