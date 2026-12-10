import SwiftUI
import Combine

struct DialogAction {
    enum Role {
        case normal
        case destructive
        case quiet
    }

    var title: String
    var role: Role = .normal
    var action: () -> Void = {}
}

struct StudioDialog: Identifiable {
    let id = UUID()
    var badge: ImageResource = .iconSnowflake
    var title: String
    var message: String
    var primary: DialogAction
    var secondary: DialogAction? = DialogAction(title: "Not now", role: .quiet)
}

@MainActor
final class DialogCenter: ObservableObject {
    static let shared = DialogCenter()

    @Published private(set) var current: StudioDialog?
    @Published private(set) var hosts: [UUID] = []

    func present(_ dialog: StudioDialog) {
        SoundBoard.shared.play(.dialog)
        Haptics.warning()
        current = dialog
    }

    func resolve(_ action: DialogAction?) {
        current = nil
        action?.action()
    }

    func attach(_ id: UUID) {
        hosts.removeAll { $0 == id }
        hosts.append(id)
    }

    func detach(_ id: UUID) {
        hosts.removeAll { $0 == id }
    }
}

private struct DialogHost: ViewModifier {
    @ObservedObject private var center = DialogCenter.shared
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .overlay {
                ZStack {
                    if let dialog = center.current, center.hosts.last == id {
                        Color.night.opacity(0.72)
                            .ignoresSafeArea()
                            .transition(.opacity)
                            .onTapGesture {
                                center.resolve(nil)
                            }
                        DialogCard(dialog: dialog) { action in
                            center.resolve(action)
                        }
                        .padding(.horizontal, 28)
                        .transition(.asymmetric(insertion: .scale(scale: 0.86).combined(with: .opacity), removal: .scale(scale: 1.04).combined(with: .opacity)))
                    }
                }
                .animation(.spring(response: 0.38, dampingFraction: 0.78), value: center.current?.id)
            }
            .onAppear {
                center.attach(id)
            }
            .onDisappear {
                center.detach(id)
            }
    }
}

extension View {
    func dialogHost() -> some View {
        modifier(DialogHost())
    }
}

private struct DialogCard: View {
    let dialog: StudioDialog
    let resolve: (DialogAction?) -> Void

    var body: some View {
        VStack(spacing: 16) {
            badge
            copy
            actions
        }
        .padding(.top, 26)
        .padding([.horizontal, .bottom], 20)
        .background {
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(Color.ink)
                .overlay {
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .fill(RadialGradient(colors: [Color.azure.opacity(0.28), .clear], center: .top, startRadius: 0, endRadius: 240))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .strokeBorder(LinearGradient.frostLine, lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.5), radius: 30, y: 16)
        }
    }

    private var badge: some View {
        Image(dialog.badge)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: 26, height: 26)
            .foregroundStyle(Color.snow)
            .frame(width: 58, height: 58)
            .background {
                Circle()
                    .fill(LinearGradient.iris)
                    .shadow(color: Color.azure.opacity(0.6), radius: 16)
            }
    }

    private var copy: some View {
        VStack(spacing: 8) {
            Text(dialog.title)
                .font(.display(30))
                .foregroundStyle(Color.snow)
                .multilineTextAlignment(.center)
                .slanted(0.1)
                .wraps()
            Text(dialog.message)
                .font(.studio(16))
                .foregroundStyle(Color.mist)
                .multilineTextAlignment(.center)
                .wraps()
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            actionButton(dialog.primary)
            if let secondary = dialog.secondary {
                actionButton(secondary)
            }
        }
        .padding(.top, 4)
    }

    private func actionButton(_ action: DialogAction) -> some View {
        Button {
            Haptics.tap()
            resolve(action)
        } label: {
            Text(action.title)
                .font(.studio(17, .bold))
                .multilineTextAlignment(.center)
                .wraps()
                .foregroundStyle(action.role == .quiet ? Color.mist : Color.snow)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background {
                    Capsule(style: .continuous)
                        .fill(background(for: action.role))
                }
        }
        .buttonStyle(PressableStyle())
    }

    private func background(for role: DialogAction.Role) -> AnyShapeStyle {
        switch role {
        case .normal: AnyShapeStyle(LinearGradient.iris)
        case .destructive: AnyShapeStyle(LinearGradient(colors: [Color.hot, Color.hot.opacity(0.7)], startPoint: .top, endPoint: .bottom))
        case .quiet: AnyShapeStyle(Color.glass)
        }
    }
}
