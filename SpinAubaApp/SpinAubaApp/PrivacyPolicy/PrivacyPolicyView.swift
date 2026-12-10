import SwiftUI

struct PrivacyPolicyView: View {
    @StateObject private var viewModel: PrivacyPolicyViewModel
    let onClose: () -> Void

    init(url: URL, onClose: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: PrivacyPolicyViewModel(url: url))
        self.onClose = onClose
    }

    var body: some View {
        ZStack {
            Color.night.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                progressLine
                page
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            RoundIconButton(systemName: "xmark", size: 42, action: onClose)
            VStack(alignment: .leading, spacing: 0) {
                Text(viewModel.title)
                    .font(.display(26))
                    .foregroundStyle(Color.snow)
                    .slanted(0.1)
                    .wraps()
                HStack(spacing: 4) {
                    Image(.iconLock)
                        .renderingMode(.template)
                        .resizable()
                        .frame(width: 11, height: 11)
                    Text(viewModel.host)
                        .font(.studio(13, .semibold))
                        .wraps()
                }
                .foregroundStyle(Color.dusk)
            }
            Spacer(minLength: 8)
            if viewModel.canGoBack {
                RoundIconButton(systemName: "chevron.left", size: 42) {
                    viewModel.goBack()
                }
            }
            RoundIconButton(systemName: "arrow.clockwise", size: 42) {
                viewModel.retry()
            }
        }
        .padding(.top, 16)
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
        .background(Color.ink.ignoresSafeArea(edges: .top))
    }

    private var progressLine: some View {
        GeometryReader { proxy in
            Capsule()
                .fill(LinearGradient(colors: [.blueDeep, .azure, .blueLift], startPoint: .leading, endPoint: .trailing))
                .frame(width: proxy.size.width * viewModel.progress)
                .shadow(color: Color.azure, radius: 4)
                .animation(.easeOut(duration: 0.25), value: viewModel.progress)
        }
        .frame(height: 3)
        .opacity(viewModel.showsProgress ? 1 : 0)
        .animation(.easeOut(duration: 0.3), value: viewModel.showsProgress)
    }

    private var page: some View {
        ZStack {
            PolicyWebView(url: viewModel.url, reloadToken: viewModel.reloadToken, backToken: viewModel.backToken, viewModel: viewModel)
                .opacity(viewModel.failed ? 0 : 1)
            if viewModel.failed {
                failure
            } else if viewModel.isLoading && viewModel.progress < 0.2 {
                loading
            }
        }
    }

    private var loading: some View {
        VStack(spacing: 14) {
            Image(.iconSnowflake)
                .renderingMode(.template)
                .resizable()
                .frame(width: 34, height: 34)
                .foregroundStyle(Color.blueLift)
                .rotationEffect(.degrees(viewModel.progress * 720))
            Text("Opening the policy")
                .font(.studio(15, .semibold))
                .foregroundStyle(Color.mist)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.night)
    }

    private var failure: some View {
        VStack(spacing: 16) {
            Image(.iconMoon)
                .renderingMode(.template)
                .resizable()
                .frame(width: 44, height: 44)
                .foregroundStyle(Color.blueLift)
            Text("The page did not load")
                .font(.display(30))
                .foregroundStyle(Color.snow)
                .multilineTextAlignment(.center)
                .wraps()
            Text("Check the connection or try again in a moment.")
                .font(.studio(16))
                .foregroundStyle(Color.mist)
                .multilineTextAlignment(.center)
                .wraps()
            GlowButton(title: "Try again") {
                viewModel.retry()
            }
            .frame(maxWidth: 260)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
