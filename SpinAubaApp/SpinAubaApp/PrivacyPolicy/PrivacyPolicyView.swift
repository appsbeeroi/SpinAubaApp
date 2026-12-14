import SwiftUI

struct PrivacyPolicyView: View {
    @StateObject private var model = PrivacyPolicyViewModel()
    let onClose: () -> Void

    var body: some View {
        FlyReader(glass: model.glass, onClose: onClose)
            .onAppear { model.begin() }
    }
}
