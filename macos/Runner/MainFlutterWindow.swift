import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    styleMask.insert(.fullSizeContentView)
    titleVisibility = .hidden
    titlebarAppearsTransparent = true
    isMovableByWindowBackground = true
    backgroundColor = .windowBackgroundColor

    if #available(macOS 11.0, *) {
      toolbarStyle = .unifiedCompact
      titlebarSeparatorStyle = .none
    }

    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    CefFlutterPlugin.register(with: flutterViewController.registrar(forPlugin: "CefFlutterPlugin"))

    super.awakeFromNib()
  }
}
