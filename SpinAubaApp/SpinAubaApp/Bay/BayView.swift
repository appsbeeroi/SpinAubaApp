import SwiftUI

struct BayView: View {
    @ObservedObject var viewModel: BayViewModel
    @Environment(\.studioTight) private var tight

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                content
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .sheet(isPresented: $viewModel.showsStopEditor) {
            BayStopEditor(viewModel: viewModel)
                .studioSheetStyle()
        }
        .sheet(isPresented: $viewModel.showsRules) {
            BayRulesSheet(viewModel: viewModel)
                .studioSheetStyle()
        }
        .fullScreenCover(isPresented: $viewModel.showsPrivacy) {
            PrivacyPolicyView {
                viewModel.showsPrivacy = false
            }
        }
    }

    private var header: some View {
        ScreenHeader(kicker: viewModel.bikeTitle, title: "Bay")
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 20) {
            cockpit
            season
            bikeName
            modes
            stops
            sounds
            rules
            data
            privacy
            GhostButton(title: "Rate SpinAuba", tint: .blueLift, icon: .iconSnowflake) {
                viewModel.rate()
            }
            Text(viewModel.footerNote)
                .font(.studio(13))
                .foregroundStyle(Color.dusk)
                .wraps()
            Text(viewModel.versionText)
                .font(.studio(12, .semibold))
                .foregroundStyle(Color.dusk)
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 130)
    }

    private var cockpit: some View {
        VStack(spacing: 16) {
            TimelineView(.animation) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [Color.azure.opacity(0.4), .clear], center: .center, startRadius: 30, endRadius: 150))
                    Circle()
                        .trim(from: 0, to: 0.24)
                        .stroke(LinearGradient.iris, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(t * 30))
                        .frame(width: tight ? 108 : 214, height: tight ? 108 : 214)
                    Image(.flywheelDial)
                        .resizable()
                        .scaledToFit()
                        .frame(width: tight ? 92 : 190, height: tight ? 92 : 190)
                        .rotationEffect(.degrees(sin(t * 0.5) * 30))
                }
                .frame(height: tight ? 118 : 230)
            }
            HStack(spacing: 10) {
                ForEach(viewModel.gauges) { gauge in
                    VStack(spacing: 2) {
                        Text(gauge.value)
                            .font(.display(28))
                            .foregroundStyle(Color.snow)
                        Text(gauge.title.uppercased())
                            .font(.studio(10, .bold))
                            .tracking(1.4)
                            .foregroundStyle(Color.dusk)
                            .wraps()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.night.opacity(0.55)))
                }
            }
        }
        .glassPanel(radius: 32)
    }

    private var bikeName: some View {
        StudioField(title: "Bike name", text: $viewModel.bikeName, prompt: "Night Bike")
    }

    private var modes: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "Flywheel feel")
            ForEach(viewModel.modes) { mode in
                modeRow(mode)
            }
        }
    }

    private func modeRow(_ mode: BikeMode) -> some View {
        let isOn = viewModel.bay.mode == mode
        return Button {
            viewModel.selectMode(mode)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(isOn ? Color.snow : Color.hairline, lineWidth: 2)
                    if isOn {
                        Circle().fill(Color.snow).padding(6)
                    }
                }
                .frame(width: 24, height: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.title)
                        .font(.display(22, .heavy))
                        .foregroundStyle(Color.snow)
                    Text(mode.caption)
                        .font(.studio(14))
                        .foregroundStyle(isOn ? Color.snow.opacity(0.85) : Color.dusk)
                        .multilineTextAlignment(.leading)
                        .wraps()
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .background {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(isOn ? AnyShapeStyle(LinearGradient.iris) : AnyShapeStyle(Color.ink.opacity(0.82)))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(isOn ? Color.white.opacity(0.3) : Color.hairline, lineWidth: 1))
            }
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isOn)
    }

    private var stops: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(title: "Resistance stops", detail: "\(viewModel.stopCount)")
            HStack(spacing: 6) {
                ForEach(Array(viewModel.bay.stopNames.enumerated()), id: \.offset) { index, name in
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(LinearGradient.iris)
                            .frame(height: 10 + CGFloat(index) * 6)
                            .opacity(0.45 + Double(index) / Double(max(viewModel.stopCount, 1)) * 0.55)
                        Text(name)
                            .font(.studio(11, .bold))
                            .foregroundStyle(Color.mist)
                            .multilineTextAlignment(.center)
                            .wraps()
                    }
                    .frame(maxWidth: .infinity, alignment: .bottom)
                }
            }
            .frame(minHeight: 70, alignment: .bottom)
            HStack(spacing: 10) {
                RoundIconButton(systemName: "minus", size: 40) {
                    viewModel.stepStops(-1)
                }
                RoundIconButton(systemName: "plus", size: 40) {
                    viewModel.stepStops(1)
                }
                GhostButton(title: "Rename stops", tint: .blueLift) {
                    viewModel.openStopEditor()
                }
            }
        }
        .glassPanel(radius: 28)
    }

    private var sounds: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(title: "Sounds", detail: "Tap the note to listen")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(viewModel.cues) { cue in
                    soundPad(cue)
                }
            }
        }
    }

    private func soundPad(_ cue: SoundCue) -> some View {
        let isOn = !viewModel.isMuted(cue)
        return HStack(spacing: 10) {
            Button {
                viewModel.toggleCue(cue)
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Image(isOn ? .iconSpark : .iconMoon)
                        .renderingMode(.template)
                        .resizable()
                        .frame(width: 18, height: 18)
                        .foregroundStyle(isOn ? Color.zone : Color.dusk)
                    Text(cue.title)
                        .font(.studio(15, .bold))
                        .foregroundStyle(isOn ? Color.snow : Color.dusk)
                        .multilineTextAlignment(.leading)
                        .wraps()
                    Text(isOn ? "On" : "Muted")
                        .font(.studio(12, .semibold))
                        .foregroundStyle(isOn ? Color.zone : Color.dusk)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(PressableStyle(scale: 0.96))
            Button {
                viewModel.preview(cue)
            } label: {
                Image(systemName: "music.note")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.snow)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color.azure.opacity(0.4)))
            }
            .buttonStyle(PressableStyle(scale: 0.85))
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.ink.opacity(0.85))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(isOn ? Color.zone.opacity(0.4) : Color.hairline, lineWidth: 1))
        }
    }

    private var rules: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(title: "Scoring rules", detail: viewModel.rulesMatchBundle ? "Studio" : "Custom")
            Text(viewModel.rulesSummary)
                .font(.studio(15, .semibold))
                .foregroundStyle(Color.snow)
                .wraps()
            Text("Grace is how long you can drift outside the band before it starts to cost you.")
                .font(.studio(14))
                .foregroundStyle(Color.dusk)
                .wraps()
            GhostButton(title: "Tune rules", tint: .blueLift, icon: .iconSnowflake) {
                viewModel.openRules()
            }
            FrostToggle(title: "Free Lane", detail: "Open every studio class on the Lane without earning stars first.", isOn: Binding(get: { viewModel.bay.freeLane }, set: { viewModel.setFreeLane($0) }))
                .padding(.top, 4)
        }
        .glassPanel(radius: 28)
    }

    private var data: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "Studio data")
            GhostButton(title: "Erase all rides", tint: .hot) {
                viewModel.requestEraseRuns()
            }
            GhostButton(title: "Erase my classes", tint: .hot) {
                viewModel.requestEraseClasses()
            }
        }
    }

    private var season: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title: "Green season", detail: "\(viewModel.seasonMinutes) / \(viewModel.seasonGoal) min")
            Text(viewModel.seasonLine)
                .font(.studio(15, .semibold))
                .foregroundStyle(Color.snow)
                .wraps()
        }
        .glassPanel(radius: 28)
    }

    private var privacy: some View {
        Button {
            viewModel.openPrivacy()
        } label: {
            HStack(spacing: 14) {
                Image(.iconLock)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 20, height: 20)
                    .foregroundStyle(Color.snow)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(LinearGradient.iris))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Privacy Policy")
                        .font(.studio(17, .bold))
                        .foregroundStyle(Color.snow)
                    Text("How SpinAuba treats your data")
                        .font(.studio(14))
                        .foregroundStyle(Color.dusk)
                        .wraps()
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.blueLift)
            }
            .padding(16)
            .background {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.ink.opacity(0.88))
                    .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(LinearGradient.frostLine, lineWidth: 1))
            }
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }
}
