import SwiftUI

struct RideView: View {
    @StateObject private var viewModel: RideViewModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.studioTight) private var tight

    init(request: RideRequest, onClose: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: RideViewModel(request: request, onClose: onClose))
    }

    var body: some View {
        ZStack {
            StudioBackdrop(image: .backgroundRide)
            glow
            if viewModel.phase == .finished {
                RideFinishView(viewModel: viewModel)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                cockpit
                    .transition(.opacity)
            }
            overlays
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: viewModel.phase)
        .dialogHost()
        .onAppear { viewModel.start() }
        .onDisappear { viewModel.stop() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                viewModel.handleBackground()
            }
        }
    }

    private var glow: some View {
        RadialGradient(colors: [viewModel.zoneColor.opacity(viewModel.zone == .inBand ? 0.28 : 0.12), .clear], center: .center, startRadius: 0, endRadius: 380)
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.4), value: viewModel.zone)
            .allowsHitTesting(false)
    }

    private var cockpit: some View {
        VStack(spacing: 0) {
            header
            ribbon
            Spacer(minLength: tight ? 0 : 8)
            readout
            Spacer(minLength: tight ? 0 : 8)
            controls
            PedalKey(pulse: viewModel.pedalPulse) {
                viewModel.pedal()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundIconButton(systemName: "xmark", size: 42) {
                viewModel.requestLeave()
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.blockCounter.uppercased())
                    .font(.studio(12, .bold))
                    .tracking(2)
                    .foregroundStyle(Color.blueLift)
                    .wraps()
                Text(viewModel.blockTitle)
                    .font(.display(tight ? 24 : 30))
                    .foregroundStyle(Color.snow)
                    .slanted(0.1)
                    .wraps()
                Text(viewModel.studioClass.title)
                    .font(.studio(14, .semibold))
                    .foregroundStyle(Color.dusk)
                    .wraps()
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 0) {
                Text(viewModel.remainingText)
                    .font(.display(tight ? 28 : 38))
                    .foregroundStyle(Color.snow)
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                Text("LEFT")
                    .font(.studio(11, .bold))
                    .tracking(2)
                    .foregroundStyle(Color.dusk)
            }
        }
        .padding(.top, tight ? 8 : 16)
        .padding(.horizontal, 20)
    }

    private var ribbon: some View {
        BlockRibbon(blocks: viewModel.blocks, height: tight ? 32 : 44, activeIndex: viewModel.blockIndex, progress: viewModel.blockProgress) { index in
            viewModel.peek(index)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
    }

    private var readout: some View {
        HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(viewModel.zoneTitle.uppercased())
                    .font(.studio(13, .bold))
                    .tracking(2.2)
                    .foregroundStyle(viewModel.zoneColor)
                    .wraps()
                Text(viewModel.rpmText)
                    .font(.display(tight ? 78 : 132))
                    .foregroundStyle(viewModel.zone == .inBand ? Color.zone : Color.snow)
                    .monospacedDigit()
                    .slanted(0.08)
                    .shadow(color: viewModel.zoneColor.opacity(0.5), radius: 24)
                Text("RPM")
                    .font(.display(20, .heavy))
                    .tracking(4)
                    .foregroundStyle(Color.mist)
                Text(viewModel.targetText)
                    .font(.studio(15, .semibold))
                    .foregroundStyle(Color.mist)
                    .wraps()
                scoreChip
            }
            Spacer(minLength: 0)
            ZoneScale(position: viewModel.scalePosition(for: viewModel.rpm), band: viewModel.bandSpan, zone: viewModel.zone, color: viewModel.zoneColor)
                .frame(width: 56)
                .frame(maxHeight: tight ? 168 : 330)
        }
        .padding(.horizontal, 24)
    }

    private var scoreChip: some View {
        HStack(spacing: 8) {
            Image(.starFull)
                .resizable()
                .frame(width: 18, height: 18)
            Text("\(viewModel.liveScoreText) in the band")
                .font(.studio(14, .bold))
                .foregroundStyle(Color.snow)
                .wraps()
        }
        .padding(.vertical, 7)
        .padding(.horizontal, 12)
        .background(Capsule().fill(Color.glass))
        .padding(.top, 6)
    }

    private var controls: some View {
        HStack(alignment: .center, spacing: 16) {
            ResistanceDial(
                angle: viewModel.stopAngle,
                spin: viewModel.wheelAngle,
                glow: viewModel.glowColor,
                stopName: viewModel.stopName,
                onDrag: { viewModel.dialMoved(angle: $0) }
            )
            .frame(width: tight ? 112 : 168, height: tight ? 112 : 168)
            VStack(spacing: 10) {
                stopStepper
                GhostButton(title: viewModel.phase == .paused ? "Resume" : "Pause", icon: .iconMoon) {
                    viewModel.togglePause()
                }
                GhostButton(title: "Skip block", tint: .mist) {
                    viewModel.requestSkip()
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
    }

    private var stopStepper: some View {
        HStack(spacing: 8) {
            RoundIconButton(systemName: "minus", size: 36) {
                viewModel.stepStop(-1)
            }
            VStack(spacing: 0) {
                Text("STOP")
                    .font(.studio(10, .bold))
                    .tracking(1.6)
                    .foregroundStyle(Color.dusk)
                Text(viewModel.stopName)
                    .font(.display(20, .heavy))
                    .foregroundStyle(Color.snow)
                    .multilineTextAlignment(.center)
                    .wraps()
            }
            .frame(maxWidth: .infinity)
            RoundIconButton(systemName: "plus", size: 36) {
                viewModel.stepStop(1)
            }
        }
    }

    @ViewBuilder
    private var overlays: some View {
        if case .countdown(let value) = viewModel.phase {
            countdown(value)
        }
        if viewModel.phase == .paused {
            RidePausePanel(viewModel: viewModel)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
        if let block = viewModel.peekBlock {
            peekCard(block)
                .transition(.scale(scale: 0.9).combined(with: .opacity))
        }
    }

    private func countdown(_ value: Int) -> some View {
        ZStack {
            Color.night.opacity(0.55)
                .ignoresSafeArea()
            VStack(spacing: 8) {
                Text("\(value)")
                    .font(.display(180))
                    .foregroundStyle(LinearGradient.iris)
                    .slanted(0.14)
                    .shadow(color: Color.azure, radius: 30)
                    .id(value)
                    .transition(.scale(scale: 1.6).combined(with: .opacity))
                Text("Feet on the pedals")
                    .font(.studio(17, .semibold))
                    .foregroundStyle(Color.mist)
                    .wraps()
            }
        }
        .allowsHitTesting(false)
    }

    private func peekCard(_ block: ZoneBlock) -> some View {
        ZStack {
            Color.night.opacity(0.6)
                .ignoresSafeArea()
                .onTapGesture { viewModel.closePeek() }
            VStack(alignment: .leading, spacing: 12) {
                Text("COMING UP")
                    .font(.studio(12, .bold))
                    .tracking(2)
                    .foregroundStyle(Color.blueLift)
                Text(block.name)
                    .font(.display(36))
                    .foregroundStyle(Color.snow)
                    .slanted(0.1)
                    .wraps()
                HStack(spacing: 20) {
                    peekFact("Target", "\(block.targetRpm)")
                    peekFact("Band", "\(block.rpmBand.lowerBound)–\(block.rpmBand.upperBound)")
                    peekFact("Time", StudioFormat.clock(block.durationSec))
                }
                if block.isHill {
                    Text("Hill block. Turn the resistance up and keep the cadence low and steady.")
                        .font(.studio(15))
                        .foregroundStyle(Color.mist)
                        .wraps()
                }
                GhostButton(title: "Back to the ride") {
                    viewModel.closePeek()
                }
            }
            .glassPanel(radius: 30, padding: 22)
            .padding(.horizontal, 24)
        }
    }

    private func peekFact(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.studio(11, .bold))
                .tracking(1.6)
                .foregroundStyle(Color.dusk)
            Text(value)
                .font(.display(26, .heavy))
                .foregroundStyle(Color.snow)
        }
    }
}
