import SwiftUI

struct ScreenHeader<Trailing: View>: View {
    let kicker: String
    let title: String
    @ViewBuilder var trailing: () -> Trailing
    @Environment(\.studioTight) private var tight

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(kicker.uppercased())
                    .font(.studio(12, .bold))
                    .tracking(2.4)
                    .foregroundStyle(Color.blueLift)
                    .wraps()
                Text(title)
                    .font(.display(tight ? 32 : 40))
                    .foregroundStyle(Color.snow)
                    .slanted(0.12)
                    .wraps()
            }
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.top, tight ? 8 : 16)
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
    }
}

extension ScreenHeader where Trailing == EmptyView {
    init(kicker: String, title: String) {
        self.kicker = kicker
        self.title = title
        self.trailing = { EmptyView() }
    }
}

struct SectionLabel: View {
    let title: String
    var detail: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title.uppercased())
                .font(.studio(12, .bold))
                .tracking(2)
                .foregroundStyle(Color.mist.opacity(0.8))
                .wraps()
            Rectangle()
                .fill(Color.hairline)
                .frame(height: 1)
                .frame(maxWidth: .infinity)
                .alignmentGuide(.firstTextBaseline) { d in d[.bottom] - 4 }
            if let detail {
                Text(detail)
                    .font(.studio(13, .semibold))
                    .foregroundStyle(Color.dusk)
                    .wraps()
            }
        }
    }
}
