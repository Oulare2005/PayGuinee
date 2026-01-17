import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    // Enregistrer le plugin USSD pour PayGuinee
    let controller = window?.rootViewController as! FlutterViewController
    UssdPlugin.register(with: self.registrar(forPlugin: "UssdPlugin")!)

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
