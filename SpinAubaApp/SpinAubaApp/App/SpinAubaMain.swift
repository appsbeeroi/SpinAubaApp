import SwiftUI
import UIKit
import AppsFlyerLib
import UserNotifications

enum StudioPlate {
    static var number: String? {
        FlyLoom.read("kfzfnfzlgnnknhjjxlgx")
    }
}

final class StudioAppDelegate: NSObject, UIApplicationDelegate, AppsFlyerLibDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        FlyBell.open(launchOptions)
        UNUserNotificationCenter.current().delegate = self
        let flyer = AppsFlyerLib.shared()
        flyer.appsFlyerDevKey = FlySeal.mark ?? ""
        flyer.appleAppID = StudioPlate.number ?? ""
        flyer.waitForATTUserAuthorization(timeoutInterval: 60)
        flyer.delegate = self
        flyer.isDebug = false
        if application.applicationState == .active {
            flyer.start()
        }
        return true
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        AppsFlyerLib.shared().start()
    }

    func onConversionDataSuccess(_ conversionInfo: [AnyHashable: Any]) {}

    func onConversionDataFail(_ error: any Error) {}

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound, .badge])
    }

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
                .modifier(StudioMeasure())
        }
    }
}
