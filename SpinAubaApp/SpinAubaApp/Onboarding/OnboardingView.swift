import SwiftUI

struct OnboardingView: View {
    @StateObject private var viewModel = OnboardingViewModel()
    let onFinish: () -> Void

    var body: some View {
        ZStack {
            StudioBackdrop(image: .backgroundFloor)
            SnowfallLayer(count: 26, speed: 0.7, opacity: 0.5)
            VStack(spacing: 0) {
                header
                pager
                footer
            }
        }
    }

    private var header: some View {
        HStack {
            Text(viewModel.stepText)
                .font(.display(20, .heavy))
                .foregroundStyle(Color.blueLift)
                .contentTransition(.numericText())
                .animation(.snappy, value: viewModel.index)
            Spacer()
            if !viewModel.isLast {
                Button {
                    Haptics.tap()
                    viewModel.skip(finish: onFinish)
                } label: {
                    Text("Skip")
                        .font(.studio(16, .semibold))
                        .foregroundStyle(Color.mist)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 16)
                        .background(Capsule().fill(Color.glass))
                }
                .buttonStyle(PressableStyle())
            }
        }
        .padding(.top, 16)
        .padding(.horizontal, 20)
    }

    private var pager: some View {
        TabView(selection: $viewModel.index) {
            ForEach(viewModel.pages) { page in
                OnboardingPageView(page: page, viewModel: viewModel)
                    .tag(page.id)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: viewModel.index)
    }

    private var footer: some View {
        VStack(spacing: 18) {
            indicator
            GlowButton(title: viewModel.primaryTitle, icon: viewModel.isLast ? .iconSpark : nil) {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                    viewModel.next(finish: onFinish)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
    }

    private var indicator: some View {
        HStack(spacing: 8) {
            ForEach(viewModel.pages) { page in
                Capsule()
                    .fill(page.id == viewModel.index ? AnyShapeStyle(LinearGradient.iris) : AnyShapeStyle(Color.white.opacity(0.16)))
                    .frame(width: page.id == viewModel.index ? 34 : 8, height: 8)
                    .shadow(color: page.id == viewModel.index ? Color.azure.opacity(0.7) : .clear, radius: 6)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: viewModel.index)
    }
}

private struct OnboardingPageView: View {
    let page: OnboardingViewModel.Page
    @ObservedObject var viewModel: OnboardingViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                art
                    .frame(height: page.art == .night ? 230 : 300)
                copy
                if page.art == .night {
                    setup
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 36)
        }
        .scrollIndicators(.hidden)
        .mask(edgeFade)
    }

    private var edgeFade: some View {
        VStack(spacing: 0) {
            Color.black
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 32)
        }
    }

    @ViewBuilder
    private var art: some View {
        switch page.art {
        case .flywheel: FlywheelArt()
        case .zone: ZoneArt()
        case .stars: StarsArt()
        case .night: NightArt(days: viewModel.daysToNight)
        }
    }

    private var copy: some View {
        VStack(spacing: 10) {
            Text(page.kicker.uppercased())
                .font(.studio(12, .bold))
                .tracking(2.4)
                .foregroundStyle(Color.blueLift)
                .wraps()
            Text(page.title)
                .font(.display(44))
                .foregroundStyle(Color.snow)
                .multilineTextAlignment(.center)
                .slanted(0.14)
                .wraps()
            Text(page.body)
                .font(.studio(17))
                .foregroundStyle(Color.mist)
                .multilineTextAlignment(.center)
                .wraps()
        }
    }

    private var setup: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionLabel(title: "Minutes in the band tonight")
            HStack(spacing: 8) {
                ForEach(viewModel.pledgeOptions, id: \.self) { minutes in
                    ChoiceChip(title: "\(minutes) min", isOn: viewModel.pledgeMinutes == minutes) {
                        viewModel.selectPledge(minutes)
                    }
                }
            }
            SectionLabel(title: "Bike feel")
            HStack(spacing: 8) {
                ForEach(BikeMode.allCases) { mode in
                    ChoiceChip(title: mode.title, isOn: viewModel.bikeMode == mode) {
                        viewModel.selectMode(mode)
                    }
                }
            }
            SectionLabel(title: "Your night")
            nightPicker
        }
        .glassPanel()
    }

    private var nightPicker: some View {
        HStack(spacing: 12) {
            RoundIconButton(systemName: "chevron.left", size: 40) {
                viewModel.shiftNight(by: -1)
            }
            VStack(spacing: 2) {
                Text(viewModel.nightText)
                    .font(.studio(16, .bold))
                    .foregroundStyle(Color.snow)
                    .multilineTextAlignment(.center)
                    .wraps()
                Text("\(viewModel.daysToNight) nights to go")
                    .font(.studio(14))
                    .foregroundStyle(Color.dusk)
                    .wraps()
            }
            .frame(maxWidth: .infinity)
            RoundIconButton(systemName: "chevron.right", size: 40) {
                viewModel.shiftNight(by: 1)
            }
        }
    }
}

private struct FlywheelArt: View {
    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Color.azure.opacity(0.45), .clear], center: .center, startRadius: 10, endRadius: 170))
                Circle()
                    .trim(from: 0, to: 0.32)
                    .stroke(LinearGradient.iris, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .frame(width: 262, height: 262)
                    .rotationEffect(.degrees(t * 90))
                Image(.flywheelDial)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 230, height: 230)
                    .rotationEffect(.degrees(t * 40))
                Image(.iconSnowflake)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 22, height: 22)
                    .foregroundStyle(Color.snow)
                    .offset(x: 120, y: -110)
                    .rotationEffect(.degrees(sin(t) * 8))
            }
        }
    }
}

private struct ZoneArt: View {
    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let value = 0.5 + sin(t * 1.3) * 0.32
            HStack(alignment: .center, spacing: 28) {
                VStack(alignment: .trailing, spacing: 6) {
                    Text("\(Int(62 + value * 50))")
                        .font(.display(96))
                        .foregroundStyle(abs(value - 0.5) < 0.16 ? Color.zone : Color.snow)
                        .monospacedDigit()
                    Text("RPM")
                        .font(.studio(14, .bold))
                        .tracking(3)
                        .foregroundStyle(Color.mist)
                }
                scale(value: value)
            }
        }
    }

    private func scale(value: Double) -> some View {
        GeometryReader { proxy in
            let h = proxy.size.height
            ZStack(alignment: .top) {
                Capsule()
                    .fill(LinearGradient(colors: [Color.hot.opacity(0.55), Color.low, Color.low.opacity(0.6)], startPoint: .top, endPoint: .bottom))
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.zone.opacity(0.85))
                    .frame(height: h * 0.32)
                    .offset(y: h * 0.34)
                    .shadow(color: Color.zone.opacity(0.6), radius: 12)
                Capsule()
                    .fill(Color.snow)
                    .frame(width: 52, height: 8)
                    .shadow(color: .white, radius: 6)
                    .offset(y: h * (1 - value) - 4)
            }
        }
        .frame(width: 40, height: 260)
    }
}

private struct StarsArt: View {
    @State private var appear = false

    var body: some View {
        VStack(spacing: 30) {
            HStack(spacing: 14) {
                ForEach(0..<3, id: \.self) { index in
                    Image(.starFull)
                        .resizable()
                        .frame(width: index == 1 ? 96 : 72, height: index == 1 ? 96 : 72)
                        .shadow(color: Color.azure.opacity(0.7), radius: 18)
                        .scaleEffect(appear ? 1 : 0.2)
                        .rotationEffect(.degrees(appear ? 0 : -40))
                        .offset(y: index == 1 ? -18 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.5).delay(Double(index) * 0.12), value: appear)
                }
            }
            BlockRibbon(blocks: Self.sample, height: 64, scores: [0.92, 0.88, 0.74, 0.95, 0.6, 0.9])
                .padding(.horizontal, 30)
        }
        .onAppear { appear = true }
        .onDisappear { appear = false }
    }

    private static let sample: [ZoneBlock] = [
        ZoneBlock(name: "A", targetRpm: 80, rpmBand: 72...88, durationSec: 60),
        ZoneBlock(name: "B", targetRpm: 90, rpmBand: 82...98, durationSec: 90),
        ZoneBlock(name: "C", targetRpm: 70, rpmBand: 64...76, durationSec: 80, isHill: true),
        ZoneBlock(name: "D", targetRpm: 96, rpmBand: 90...102, durationSec: 60),
        ZoneBlock(name: "E", targetRpm: 66, rpmBand: 60...72, durationSec: 70, isHill: true),
        ZoneBlock(name: "F", targetRpm: 78, rpmBand: 70...86, durationSec: 60)
    ]
}

private struct NightArt: View {
    let days: Int

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Color.blueDeep.opacity(0.6), .clear], center: .center, startRadius: 0, endRadius: 160))
                Image(.ornament)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 150, height: 150)
                    .rotationEffect(.degrees(sin(t * 1.4) * 7), anchor: .top)
                    .offset(x: -58, y: -8)
                VStack(spacing: 0) {
                    Text("\(days)")
                        .font(.display(72))
                        .foregroundStyle(Color.snow)
                    Text("NIGHTS")
                        .font(.studio(12, .bold))
                        .tracking(3)
                        .foregroundStyle(Color.mist)
                }
                .offset(x: 86, y: 18)
                Image(.frostPassBadge)
                    .resizable()
                    .frame(width: 54, height: 54)
                    .offset(x: -132, y: 68 + sin(t * 1.1) * 6)
                Image(.iconSpark)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 28, height: 28)
                    .foregroundStyle(Color.blueLift)
                    .opacity(0.5 + sin(t * 2.4) * 0.5)
                    .offset(x: 124, y: -72)
            }
        }
    }
}
