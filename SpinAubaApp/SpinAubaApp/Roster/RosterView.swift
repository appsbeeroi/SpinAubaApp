import SwiftUI

struct RosterView: View {
    @ObservedObject var viewModel: RosterViewModel

    var body: some View {
        VStack(spacing: 0) {
            header
            filters
            ScrollView {
                content
            }
            .scrollIndicators(.hidden)
        }
        .sheet(isPresented: detailBinding) {
            RosterClassDetail(viewModel: viewModel)
                .studioSheetStyle()
        }
        .sheet(item: $viewModel.editor) { editor in
            ClassEditorView(editor: editor)
                .interactiveDismissDisabled()
                .studioSheetStyle()
        }
    }

    private var detailBinding: Binding<Bool> {
        Binding(get: { viewModel.detailId != nil }, set: { if !$0 { viewModel.closeDetail() } })
    }

    private var header: some View {
        ScreenHeader(kicker: viewModel.summary, title: "Roster") {
            Button {
                Haptics.tap()
                viewModel.newClass()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(Color.snow)
                    .frame(width: 52, height: 52)
                    .background {
                        Circle()
                            .fill(LinearGradient.iris)
                            .shadow(color: Color.azure.opacity(0.6), radius: 12, y: 4)
                    }
            }
            .buttonStyle(PressableStyle(scale: 0.88))
            .padding(.bottom, 4)
        }
    }

    private var filters: some View {
        HStack(spacing: 8) {
            ForEach(RosterViewModel.Filter.allCases) { item in
                ChoiceChip(title: item.title, isOn: viewModel.filter == item) {
                    viewModel.setFilter(item)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 26) {
            if viewModel.reels.isEmpty {
                emptyState
            }
            ForEach(viewModel.reels) { reel in
                reelView(reel)
            }
            archive
        }
        .padding(.top, 8)
        .padding(.bottom, 130)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: viewModel.filter)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(.iconSnowflake)
                .renderingMode(.template)
                .resizable()
                .frame(width: 40, height: 40)
                .foregroundStyle(Color.blueLift)
            Text(viewModel.emptyText)
                .font(.studio(16, .semibold))
                .foregroundStyle(Color.mist)
                .multilineTextAlignment(.center)
                .wraps()
        }
        .frame(maxWidth: .infinity)
        .glassPanel()
        .padding(.horizontal, 20)
    }

    private func reelView(_ reel: RosterViewModel.Reel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(reel.line.title)
                    .font(.display(28))
                    .foregroundStyle(Color.snow)
                    .slanted(0.1)
                Text(reel.line.caption)
                    .font(.studio(14))
                    .foregroundStyle(Color.dusk)
                    .wraps()
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            ScrollView(.horizontal) {
                LazyHStack(spacing: 14) {
                    ForEach(reel.classes) { item in
                        tape(item)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 6)
            }
            .scrollIndicators(.hidden)
        }
    }

    private func tape(_ item: StudioClass) -> some View {
        Button {
            viewModel.open(item)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            if item.isBundled {
                                Image(.iconLock)
                                    .renderingMode(.template)
                                    .resizable()
                                    .frame(width: 13, height: 13)
                                    .foregroundStyle(Color.dusk)
                            }
                            Text(item.isBundled ? "STUDIO" : "YOURS")
                                .font(.studio(11, .bold))
                                .tracking(1.6)
                                .foregroundStyle(item.isBundled ? Color.dusk : Color.zone)
                            if viewModel.isTonight(item) {
                                Text("TONIGHT")
                                    .font(.studio(10, .bold))
                                    .tracking(1.2)
                                    .foregroundStyle(Color.night)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Color.blueLift))
                            }
                        }
                        Text(item.title)
                            .font(.display(28))
                            .foregroundStyle(Color.snow)
                            .multilineTextAlignment(.leading)
                            .wraps()
                    }
                    Spacer(minLength: 0)
                }
                BlockRibbon(blocks: item.blocks, height: 58)
                HStack {
                    Text(viewModel.meta(for: item))
                        .font(.studio(14, .semibold))
                        .foregroundStyle(Color.mist)
                        .multilineTextAlignment(.leading)
                        .wraps()
                    Spacer(minLength: 6)
                    StarRow(stars: viewModel.stars(for: item), size: 15)
                }
            }
            .frame(width: 260, alignment: .leading)
            .padding(18)
            .background {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color.ink.opacity(0.88))
                    .overlay(alignment: .topTrailing) {
                        if item.isFavorite {
                            FavoriteNotch()
                                .fill(LinearGradient.iris)
                                .frame(width: 46, height: 46)
                                .overlay(alignment: .topTrailing) {
                                    Image(.starFull)
                                        .resizable()
                                        .frame(width: 14, height: 14)
                                        .padding(8)
                                }
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .strokeBorder(viewModel.isTonight(item) ? Color.blueLift.opacity(0.6) : Color.hairline, lineWidth: 1)
                    }
            }
        }
        .buttonStyle(PressableStyle(scale: 0.97))
    }

    @ViewBuilder
    private var archive: some View {
        if !viewModel.archived.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    viewModel.toggleArchiveList()
                } label: {
                    HStack {
                        Text("Archive · \(viewModel.archived.count)")
                            .font(.studio(16, .bold))
                            .foregroundStyle(Color.mist)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.mist)
                            .rotationEffect(.degrees(viewModel.showsArchive ? 180 : 0))
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.glass))
                }
                .buttonStyle(PressableStyle(scale: 0.98))
                if viewModel.showsArchive {
                    ForEach(viewModel.archived) { item in
                        archivedRow(item)
                    }
                }
            }
            .padding(.horizontal, 20)
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: viewModel.showsArchive)
        }
    }

    private func archivedRow(_ item: StudioClass) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.studio(16, .bold))
                    .foregroundStyle(Color.snow)
                    .wraps()
                Text(viewModel.meta(for: item))
                    .font(.studio(13))
                    .foregroundStyle(Color.dusk)
                    .wraps()
            }
            Spacer(minLength: 8)
            ChoiceChip(title: "Restore", isOn: false) {
                viewModel.toggleArchive(item)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.ink.opacity(0.7)))
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}

struct FavoriteNotch: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
