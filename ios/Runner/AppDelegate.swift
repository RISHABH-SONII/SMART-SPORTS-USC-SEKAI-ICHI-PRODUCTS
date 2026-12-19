import Flutter
import UIKit
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Initialize Google Maps dynamically from Info.plist or App Name (Flavor detection)
    let infoPlistApiKey = Bundle.main.object(forInfoDictionaryKey: "GoogleMapsApiKey") as? String ?? ""
    var googleMapsApiKey = infoPlistApiKey
    
    if googleMapsApiKey.isEmpty || googleMapsApiKey.hasPrefix("$") {
        let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? ""
        if appName.contains("Dev") {
            googleMapsApiKey = "AIzaSyDqXoklDV7kOQ-1YNqDyuACJ2l6lnujSAU"
        } else if appName.contains("Staging") {
            googleMapsApiKey = "AIzaSyDqXoklDV7kOQ-1YNqDyuACJ2l6lnujSAU"
        } else {
            googleMapsApiKey = "AIzaSyDafj5vYW0UXiF7b7aRLUjrcCODq5uUax4"
        }
    }
    
    GMSServices.provideAPIKey(googleMapsApiKey)
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
