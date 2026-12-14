import SwiftUI

struct FloorView: View {
    @ObservedObject var viewModel: FloorViewModel
    @Environment(\.studioTight) private var tight

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                content
            }
            .scrollIndicators(.hidden)
        }
        .sheet(isPresented: $viewModel.showsClassPicker) {
            FloorClassPicker(viewModel: viewModel)
                .studioSheetStyle()
        }
        .sheet(isPresented: $viewModel.showsMidnightEditor) {
            FloorMidnightEditor(viewModel: viewModel)
                .studioSheetStyle()
        }
        .sheet(isPresented: $viewModel.showsNightEditor) {
            FloorNightEditor(viewModel: viewModel)
                .presentationDetents([.medium])
                .studioSheetStyle()
        }
    }

    private var header: some View {
        ScreenHeader(kicker: viewModel.greeting, title: "SpinAuba") {
            nightChip
        }
    }

    private var nightChip: some View {
        Button {
            Haptics.tap()
            viewModel.showsNightEditor = true
        } label: {
            HStack(spacing: 6) {
                Image(.ornament)
                    .resizable()
                    .frame(width: 26, height: 26)
                Text(viewModel.nightChip)
                    .font(.display(18, .heavy))
                    .foregroundStyle(Color.snow)
                    .wraps()
            }
            .padding(.leading, 6)
            .padding(.trailing, 14)
            .padding(.vertical, 6)
            .background {
                Capsule()
                    .fill(Color.ink.opacity(0.85))
                    .overlay(Capsule().strokeBorder(LinearGradient.frostLine, lineWidth: 1))
            }
        }
        .buttonStyle(PressableStyle())
        .padding(.bottom, 6)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: tight ? 12 : 18) {
            Text(viewModel.subtitle)
                .font(.studio(16, .semibold))
                .foregroundStyle(Color.mist)
                .wraps()
            if viewModel.openRide != nil {
                openRideBanner
            }
            classCard
            pledgeCard
            lightPicker
            midnightCard
            GlowButton(title: "Start ride", icon: .tabFloorFill, isEnabled: viewModel.canStart) {
                viewModel.start()
            }
            .padding(.top, 4)
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 130)
    }

    private var openRideBanner: some View {
        HStack(spacing: 14) {
            Image(.iconMoon)
                .renderingMode(.template)
                .resizable()
                .frame(width: 22, height: 22)
                .foregroundStyle(Color.snow)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color.blueDeep))
            VStack(alignment: .leading, spacing: 2) {
                Text("Ride on hold")
                    .font(.studio(16, .bold))
                    .foregroundStyle(Color.snow)
                Text(viewModel.openRideText)
                    .font(.studio(14))
                    .foregroundStyle(Color.mist)
                    .wraps()
                HStack(spacing: 8) {
                    ChoiceChip(title: "Continue", isOn: true) {
                        viewModel.resumeOpen()
                    }
                    ChoiceChip(title: "Clear", isOn: false) {
                        viewModel.requestClearOpen()
                    }
                }
                .padding(.top, 6)
            }
            Spacer(minLength: 0)
        }
        .glassPanel(radius: 24, tint: .blueLift, padding: 16)
    }

    private var classCard: some View {
        Button {
            Haptics.tap()
            viewModel.showsClassPicker = true
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TONIGHT · \(viewModel.classLine)")
                            .font(.studio(12, .bold))
                            .tracking(2)
                            .foregroundStyle(Color.blueLift)
                            .wraps()
                        Text(viewModel.classTitle)
                            .font(.display(38))
                            .foregroundStyle(Color.snow)
                            .slanted(0.1)
                            .multilineTextAlignment(.leading)
                            .wraps()
                    }
                    Spacer(minLength: 8)
                    StarRow(stars: viewModel.classStars, size: 20)
                }
                BlockRibbon(blocks: viewModel.classBlocks, height: tight ? 44 : 72)
                HStack {
                    Text(viewModel.classMeta)
                        .font(.studio(15, .semibold))
                        .foregroundStyle(Color.mist)
                        .multilineTextAlignment(.leading)
                        .wraps()
                    Spacer(minLength: 8)
                    HStack(spacing: 4) {
                        Text("Change")
                            .font(.studio(15, .bold))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(Color.blueLift)
                }
            }
            .glassPanel(radius: 30, tint: viewModel.lightTint, padding: 20)
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }

    private var pledgeCard: some View {
        VStack(spacing: 6) {
            SectionLabel(title: "Tonight's promise", detail: "Drag the arc")
            PledgeArc(fraction: viewModel.pledgeFraction, progress: viewModel.pledgeProgress, tint: viewModel.lightTint) { fraction in
                viewModel.setPledge(fraction: fraction)
            }
            .frame(height: tight ? 96 : 190)
            .overlay {
                VStack(spacing: 0) {
                    Text("\(viewModel.pledgeMinutes)")
                        .font(.display(tight ? 46 : 64))
                        .foregroundStyle(Color.snow)
                        .contentTransition(.numericText(value: Double(viewModel.pledgeMinutes)))
                        .animation(.snappy, value: viewModel.pledgeMinutes)
                    Text("MINUTES IN THE BAND")
                        .font(.studio(11, .bold))
                        .tracking(1.8)
                        .foregroundStyle(Color.dusk)
                }
                .offset(y: 14)
            }
            HStack(spacing: 12) {
                RoundIconButton(systemName: "minus", size: 38) {
                    viewModel.stepPledge(-5)
                }
                Text(viewModel.pledgeCaption)
                    .font(.studio(15, .semibold))
                    .foregroundStyle(viewModel.pledgeProgress >= 1 ? Color.zone : Color.mist)
                    .multilineTextAlignment(.center)
                    .wraps()
                    .frame(maxWidth: .infinity)
                RoundIconButton(systemName: "plus", size: 38) {
                    viewModel.stepPledge(5)
                }
            }
        }
        .glassPanel(radius: 30)
    }

    private var lightPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(title: "Studio light")
            HStack(spacing: 10) {
                ForEach(viewModel.lights) { option in
                    lightTile(option)
                }
            }
        }
    }

    private func lightTile(_ option: FloorViewModel.LightOption) -> some View {
        let isOn = viewModel.light == option.light
        return Button {
            viewModel.setLight(option.light)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(option.icon)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 26, height: 26)
                    .foregroundStyle(isOn ? Color.snow : Color.blueLift)
                    .rotationEffect(.degrees(isOn ? 0 : -20))
                Text(option.light.title)
                    .font(.display(22, .heavy))
                    .foregroundStyle(Color.snow)
                Text(option.caption)
                    .font(.studio(13))
                    .foregroundStyle(isOn ? Color.snow.opacity(0.85) : Color.dusk)
                    .multilineTextAlignment(.leading)
                    .wraps()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(isOn ? AnyShapeStyle(LinearGradient.iris) : AnyShapeStyle(Color.ink.opacity(0.8)))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(isOn ? Color.white.opacity(0.3) : Color.hairline, lineWidth: 1)
                    }
                    .shadow(color: isOn ? Color.azure.opacity(0.5) : .clear, radius: 14, y: 6)
            }
        }
        .buttonStyle(PressableStyle())
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: isOn)
    }

    @ViewBuilder
    private var midnightCard: some View {
        if let midnight = viewModel.midnight {
            Button {
                viewModel.openMidnightEditor()
            } label: {
                HStack(spacing: 14) {
                    Image(.iconSpark)
                        .renderingMode(.template)
                        .resizable()
                        .frame(width: 22, height: 22)
                        .foregroundStyle(Color.snow)
                        .frame(width: 46, height: 46)
                        .background(Circle().fill(LinearGradient.iris))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MIDNIGHT BLOCK · TONIGHT ONLY")
                            .font(.studio(11, .bold))
                            .tracking(1.6)
                            .foregroundStyle(Color.blueLift)
                            .wraps()
                        Text(midnight.block.name)
                            .font(.display(24, .heavy))
                            .foregroundStyle(Color.snow)
                            .multilineTextAlignment(.leading)
                            .wraps()
                        Text(viewModel.midnightSummary)
                            .font(.studio(14))
                            .foregroundStyle(Color.mist)
                            .multilineTextAlignment(.leading)
                            .wraps()
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.blueLift)
                }
                .glassPanel(radius: 24, tint: .blueLift, padding: 16)
            }
            .buttonStyle(PressableStyle(scale: 0.98))
        } else {
            Button {
                viewModel.openMidnightEditor()
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundStyle(Color.blueLift)
                        .frame(width: 46, height: 46)
                        .background(Circle().strokeBorder(Color.blueLift.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4])))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Add a midnight block")
                            .font(.studio(17, .bold))
                            .foregroundStyle(Color.snow)
                        Text("One extra block at the end of tonight's ride. It disappears tomorrow.")
                            .font(.studio(14))
                            .foregroundStyle(Color.dusk)
                            .multilineTextAlignment(.leading)
                            .wraps()
                    }
                    Spacer(minLength: 0)
                }
                .padding(16)
                .background {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Color.hairline, style: StrokeStyle(lineWidth: 1, dash: [6, 6]))
                }
            }
            .buttonStyle(PressableStyle(scale: 0.98))
        }
    }
}

struct PledgeArc: View {
    let fraction: Double
    let progress: Double
    let tint: Color
    let onDrag: (Double) -> Void

    private let start = 150.0
    private let sweep = 240.0

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height * 1.3)
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height * 0.58)
            let radius = size * 0.42
            ZStack {
                arc(from: 0, to: 1)
                    .stroke(Color.white.opacity(0.08), style: StrokeStyle(lineWidth: 18, lineCap: .round))
                arc(from: 0, to: fraction)
                    .stroke(LinearGradient(colors: [.blueDeep, .azure, tint], startPoint: .leading, endPoint: .trailing), style: StrokeStyle(lineWidth: 18, lineCap: .round))
                    .shadow(color: Color.azure.opacity(0.6), radius: 10)
                arc(from: 0, to: fraction * progress)
                    .stroke(Color.zone, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .shadow(color: Color.zone, radius: 6)
                knob(radius: radius)
            }
            .frame(width: radius * 2, height: radius * 2)
            .position(center)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let dx = value.location.x - center.x
                        let dy = value.location.y - center.y
                        var degrees = atan2(dy, dx) * 180 / .pi
                        if degrees < 0 { degrees += 360 }
                        var relative = degrees - start
                        if relative < -60 { relative += 360 }
                        if relative > sweep + 60 { relative -= 360 }
                        onDrag(min(max(relative / sweep, 0), 1))
                    }
            )
        }
    }

    private func arc(from: Double, to: Double) -> some Shape {
        ArcShape(start: start + sweep * from, end: start + sweep * max(to, from + 0.0001))
    }

    private func knob(radius: CGFloat) -> some View {
        let angle = (start + sweep * fraction) * .pi / 180
        return Circle()
            .fill(Color.snow)
            .frame(width: 30, height: 30)
            .overlay {
                Image(.iconSnowflake)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 16, height: 16)
                    .foregroundStyle(Color.azure)
            }
            .shadow(color: Color.azure, radius: 8)
            .offset(x: cos(angle) * radius, y: sin(angle) * radius)
    }
}

struct ArcShape: Shape {
    var start: Double
    var end: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(start, end) }
        set {
            start = newValue.first
            end = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addArc(center: CGPoint(x: rect.midX, y: rect.midY), radius: min(rect.width, rect.height) / 2, startAngle: .degrees(start), endAngle: .degrees(end), clockwise: false)
        return path
    }
}
