import SwiftUI

struct FloatingTabBar: View {
    let tabs: [StudioTab]
    let selected: StudioTab
    let onSelect: (StudioTab) -> Void
    @Namespace private var bead

    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs) { tab in
                item(tab)
            }
        }
        .padding(6)
        .background {
            Capsule(style: .continuous)
                .fill(Color.ink.opacity(0.92))
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(LinearGradient.frostLine, lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.55), radius: 24, y: 12)
                .shadow(color: Color.blueDeep.opacity(0.35), radius: 30, y: 0)
        }
        .padding(.horizontal, 14)
    }

    private func item(_ tab: StudioTab) -> some View {
        let isOn = tab == selected
        return Button {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) {
                onSelect(tab)
            }
        } label: {
            VStack(spacing: 3) {
                Image(isOn ? tab.selectedIcon : tab.icon)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 26, height: 26)
                    .scaleEffect(isOn ? 1.08 : 1)
                    .rotationEffect(.degrees(isOn ? 0 : -8))
                if isOn {
                    Text(tab.title.uppercased())
                        .font(.display(13, .heavy))
                        .tracking(1.4)
                        .wraps()
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                }
            }
            .foregroundStyle(isOn ? Color.snow : Color.dusk)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background {
                if isOn {
                    beadShape
                        .matchedGeometryEffect(id: "bead", in: bead)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.88))
    }

    private var beadShape: some View {
        Capsule(style: .continuous)
            .fill(LinearGradient(colors: [.azure, .blueDeep], startPoint: .top, endPoint: .bottom))
            .overlay(alignment: .top) {
                Capsule()
                    .fill(Color.white.opacity(0.55))
                    .frame(width: 18, height: 3)
                    .padding(.top, 4)
                    .blur(radius: 0.5)
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
            }
            .shadow(color: Color.azure.opacity(0.7), radius: 14, y: 2)
            .padding(.horizontal, 2)
    }
}
