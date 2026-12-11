import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    self.title = "PhaseCue"
    self.minSize = NSSize(width: 360, height: 540)
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    let channel = FlutterMethodChannel(
      name: "com.phasecue.phasecue/platform",
      binaryMessenger: flutterViewController.registrar(forPlugin: "PhaseCuePlatformPlugin").messenger
    )
    let appDelegate = NSApp.delegate as? AppDelegate
    appDelegate?.platformChannel = channel

    channel.setMethodCallHandler { [weak self, weak appDelegate] call, result in
      switch call.method {
      case "getInitialDeepLink":
        let link = appDelegate?.pendingDeepLink
        appDelegate?.pendingDeepLink = nil
        result(link)
      case "setWindowTheme":
        let mode = call.arguments as? String ?? "dark"
        switch mode {
        case "light":
          self?.appearance = NSAppearance(named: .aqua)
        case "system":
          self?.appearance = nil
        default:
          self?.appearance = NSAppearance(named: .darkAqua)
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    super.awakeFromNib()
  }
}
