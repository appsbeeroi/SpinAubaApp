import SwiftUI
import UIKit

final class StudioAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        .portrait
    }
}

@main
struct SpinAubaMain: App {
    @UIApplicationDelegateAdaptor(StudioAppDelegate.self) private var appDelegate

    init() {
        FontRegistry.registerAll()
    }

    var body: some Scene {
        WindowGroup {
            LaunchView()
                .preferredColorScheme(.dark)
        }
    }
}
