import SwiftUI

struct TabBarView: View {
    @StateObject private var viewModel = TabBarViewModel()

    var body: some View {
        ZStack(alignment: .bottom) {
            backdrop
            content
            FloatingTabBar(tabs: viewModel.tabs, selected: viewModel.selected) { tab in
                viewModel.select(tab)
            }
            .padding(.bottom, 6)
        }
        .ignoresSafeArea(.keyboard)
        .fullScreenCover(item: $viewModel.ride) { request in
            RideView(request: request) {
                viewModel.closeRide()
            }
        }
    }

    private var backdrop: some View {
        ZStack {
            ForEach(viewModel.tabs) { tab in
                StudioBackdrop(image: tab.backdrop)
                    .opacity(tab == viewModel.selected ? 1 : 0)
            }
        }
        .animation(.easeInOut(duration: 0.6), value: viewModel.selected)
    }

    private var content: some View {
        ZStack {
            screen(for: viewModel.selected)
                .id(viewModel.selected)
                .transition(.frostReveal(from: viewModel.revealOrigin, travel: viewModel.travel))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func screen(for tab: StudioTab) -> some View {
        switch tab {
        case .floor: FloorView(viewModel: viewModel.floor)
        case .roster: RosterView(viewModel: viewModel.roster)
        case .log: LogView(viewModel: viewModel.log)
        case .lane: LaneView(viewModel: viewModel.lane)
        case .bay: BayView(viewModel: viewModel.bay)
        }
    }
}
