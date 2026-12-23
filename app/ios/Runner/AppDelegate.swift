import Flutter
import Photos
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PhotoMatchLocal") else { return }
    let channel = FlutterMethodChannel(name: "photo_match/local", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "directory":
        do {
          let fs = FileManager.default
          var folder = try fs.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                  appropriateFor: nil, create: true).appendingPathComponent("Review")
          try fs.createDirectory(at: folder, withIntermediateDirectories: true)
          var attributes = URLResourceValues()
          attributes.isExcludedFromBackup = true
          try folder.setResourceValues(attributes)
          result(folder.path)
        } catch {
          result(FlutterError(code: "directory", message: error.localizedDescription, details: nil))
        }
      case "visible":
        guard let ids = call.arguments as? [String] else {
          result(FlutterError(code: "ids", message: nil, details: nil))
          return
        }
        DispatchQueue.global(qos: .userInitiated).async {
          let options = PHFetchOptions()
          options.includeHiddenAssets = true
          let photos = PHAsset.fetchAssets(withLocalIdentifiers: ids, options: options)
          var found = [String]()
          photos.enumerateObjects { photo, _, _ in
            if photo.mediaType == .image { found.append(photo.localIdentifier) }
          }
          DispatchQueue.main.async { result(found) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
