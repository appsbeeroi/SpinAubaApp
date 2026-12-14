import SwiftUI

struct LaunchView: View {
    @StateObject private var viewModel = LaunchViewModel()
    @Environment(\.studioTight) private var tight

    var body: some View {
        ZStack {
            switch viewModel.lane {
            case .page:
                FlyReader(glass: viewModel.glass)
            case .preparing:
                if !viewModel.holding {
                    splash
                        .transition(.opacity.combined(with: .scale(scale: 1.08)))
                }
            case .native:
                native
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
            if viewModel.holding {
                splash
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.7, dampingFraction: 0.86), value: viewModel.lane)
        .animation(.spring(response: 0.7, dampingFraction: 0.86), value: viewModel.holding)
        .animation(.spring(response: 0.7, dampingFraction: 0.86), value: viewModel.stage)
        .dialogHost()
        .task {
            await viewModel.begin()
        }
    }

    @ViewBuilder
    private var native: some View {
        switch viewModel.stage {
        case .splash, .onboarding:
            OnboardingView {
                viewModel.finishOnboarding()
            }
        case .studio:
            TabBarView()
        }
    }

    private var splash: some View {
        ZStack {
            StudioBackdrop(image: .backgroundLaunch)
            SnowfallLayer(count: 54, speed: 1, opacity: 0.7)
            GeometryReader { proxy in
                mark
                    .position(x: proxy.size.width / 2, y: proxy.size.height * 0.44)
            }
            VStack {
                Spacer()
                loader
            }
        }
    }

    private var mark: some View {
        VStack(spacing: 22) {
            Wordmark(size: tight ? 56 : 74, phase: viewModel.markPhase)
                .scaleEffect(0.82 + 0.18 * viewModel.markPhase)
                .opacity(viewModel.markPhase)
                .animation(.spring(response: 0.9, dampingFraction: 0.62), value: viewModel.markPhase)
            Text(viewModel.subtitle)
                .font(.studio(17, .semibold))
                .foregroundStyle(Color.mist)
                .multilineTextAlignment(.center)
                .wraps()
                .padding(.horizontal, 40)
                .opacity(viewModel.markPhase)
                .offset(y: (1 - viewModel.markPhase) * 14)
                .animation(.easeOut(duration: 0.8).delay(0.35), value: viewModel.markPhase)
        }
    }

    private var loader: some View {
        VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(viewModel.status)
                    .font(.studio(14, .semibold))
                    .foregroundStyle(Color.mist)
                    .contentTransition(.opacity)
                    .animation(.easeInOut(duration: 0.3), value: viewModel.statusIndex)
                    .wraps()
                Spacer(minLength: 8)
                Text(viewModel.percentText)
                    .font(.display(22, .heavy))
                    .foregroundStyle(Color.snow)
                    .contentTransition(.numericText())
                    .animation(.snappy, value: viewModel.percentText)
            }
            track
        }
        .padding(.horizontal, 36)
        .padding(.bottom, tight ? 20 : 56)
    }

    private var track: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(LinearGradient(colors: [.blueDeep, .azure, .blueLift], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(proxy.size.width * viewModel.progress, 8))
                    .shadow(color: Color.azure.opacity(0.8), radius: 8)
                Image(.iconSnowflake)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 18, height: 18)
                    .foregroundStyle(Color.snow)
                    .rotationEffect(.degrees(viewModel.progress * 360))
                    .shadow(color: Color.blueLift, radius: 6)
                    .offset(x: max(proxy.size.width * viewModel.progress - 9, -2))
            }
        }
        .frame(height: 6)
    }
}
