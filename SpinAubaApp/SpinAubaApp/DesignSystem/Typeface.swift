import SwiftUI

enum TextWeight {
    case regular
    case semibold
    case bold

    var fontName: String {
        switch self {
        case .regular: "SourceSans3-Regular"
        case .semibold: "SourceSans3-SemiBold"
        case .bold: "SourceSans3-Bold"
        }
    }
}

enum DisplayWeight {
    case bold
    case heavy
    case black

    var fontName: String {
        switch self {
        case .bold: "BigShouldersDisplay-Bold"
        case .heavy: "BigShouldersDisplay-ExtraBold"
        case .black: "BigShouldersDisplay-Black"
        }
    }
}

extension Font {
    static func display(_ size: CGFloat, _ weight: DisplayWeight = .black) -> Font {
        .custom(weight.fontName, size: size, relativeTo: .largeTitle)
    }

    static func studio(_ size: CGFloat, _ weight: TextWeight = .regular) -> Font {
        .custom(weight.fontName, size: size, relativeTo: .body)
    }
}

extension View {
    func slanted(_ amount: CGFloat = 0.16) -> some View {
        transformEffect(CGAffineTransform(a: 1, b: 0, c: -amount, d: 1, tx: 0, ty: 0))
    }

    func wraps() -> some View {
        fixedSize(horizontal: false, vertical: true)
    }
}
