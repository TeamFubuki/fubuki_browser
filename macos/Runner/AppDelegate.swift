import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  private var aboutPanelController: NSWindowController?

  override func applicationDidFinishLaunching(_ notification: Notification) {
    super.applicationDidFinishLaunching(notification)
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  @IBAction func showCustomAboutPanel(_ sender: Any?) {
    if aboutPanelController == nil {
      aboutPanelController = NSWindowController(window: makeAboutPanel())
    }

    guard let window = aboutPanelController?.window else {
      return
    }

    NSApp.activate(ignoringOtherApps: true)
    window.center()
    aboutPanelController?.showWindow(sender)
    window.makeKeyAndOrderFront(sender)
  }

  private func makeAboutPanel() -> NSPanel {
    let panel = NSPanel(
      contentRect: NSRect(x: 0, y: 0, width: 420, height: 420),
      styleMask: [.titled, .closable],
      backing: .buffered,
      defer: false
    )
    panel.title = "About \(appDisplayName)"
    panel.isMovableByWindowBackground = true
    panel.isFloatingPanel = false
    panel.hidesOnDeactivate = false
    panel.center()
    panel.contentView = makeAboutContentView(frame: panel.contentRect(forFrameRect: panel.frame))

    return panel
  }

  private func makeAboutContentView(frame: NSRect) -> NSView {
    let container = NSVisualEffectView(frame: frame)
    container.material = .hudWindow
    container.blendingMode = .behindWindow
    container.state = .active

    let card = NSVisualEffectView()
    card.material = .menu
    card.blendingMode = .withinWindow
    card.state = .active
    card.wantsLayer = true
    card.layer?.cornerRadius = 24
    card.layer?.masksToBounds = true
    card.translatesAutoresizingMaskIntoConstraints = false

    let stack = NSStackView()
    stack.orientation = .vertical
    stack.alignment = .centerX
    stack.spacing = 10
    stack.edgeInsets = NSEdgeInsets(top: 28, left: 28, bottom: 28, right: 28)
    stack.translatesAutoresizingMaskIntoConstraints = false

    let imageView = NSImageView()
    imageView.image = NSApp.applicationIconImage
    imageView.imageScaling = .scaleProportionallyUpOrDown
    imageView.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      imageView.widthAnchor.constraint(equalToConstant: 96),
      imageView.heightAnchor.constraint(equalToConstant: 96),
    ])

    let nameLabel = makeLabel(
      appDisplayName,
      font: .systemFont(ofSize: 28, weight: .bold),
      color: .labelColor
    )

    let bundleLabel = makeLabel(
      bundleIdentifier,
      font: .systemFont(ofSize: 13, weight: .semibold),
      color: .secondaryLabelColor
    )

    let versionLabel = makeLabel(
      "Version \(appVersion)",
      font: .systemFont(ofSize: 16, weight: .regular),
      color: .labelColor
    )

    let copyrightLabel = makeLabel(
      bundleValue("NSHumanReadableCopyright") ?? "",
      font: .systemFont(ofSize: 12, weight: .regular),
      color: .tertiaryLabelColor
    )
    copyrightLabel.maximumNumberOfLines = 2

    stack.addArrangedSubview(imageView)
    stack.addArrangedSubview(nameLabel)
    stack.addArrangedSubview(bundleLabel)
    stack.addArrangedSubview(versionLabel)
    stack.addArrangedSubview(copyrightLabel)
    card.addSubview(stack)
    container.addSubview(card)

    NSLayoutConstraint.activate([
      card.centerXAnchor.constraint(equalTo: container.centerXAnchor),
      card.centerYAnchor.constraint(equalTo: container.centerYAnchor),
      card.leadingAnchor.constraint(greaterThanOrEqualTo: container.leadingAnchor, constant: 32),
      card.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -32),
      stack.leadingAnchor.constraint(equalTo: card.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: card.trailingAnchor),
      stack.topAnchor.constraint(equalTo: card.topAnchor),
      stack.bottomAnchor.constraint(equalTo: card.bottomAnchor),
    ])

    return container
  }

  private var appDisplayName: String {
    bundleValue("CFBundleName") ?? "Fubuki Browser"
  }

  private var bundleIdentifier: String {
    Bundle.main.bundleIdentifier ?? "fubuki_browser"
  }

  private var appVersion: String {
    let version = bundleValue("CFBundleShortVersionString") ?? "0.1.0"
    let build = bundleValue("CFBundleVersion") ?? "1"
    return "\(version) (\(build))"
  }

  private func bundleValue(_ key: String) -> String? {
    Bundle.main.object(forInfoDictionaryKey: key) as? String
  }

  private func makeLabel(_ text: String, font: NSFont, color: NSColor) -> NSTextField {
    let label = NSTextField(labelWithString: text)
    label.font = font
    label.textColor = color
    label.alignment = .center
    label.lineBreakMode = .byWordWrapping
    label.maximumNumberOfLines = 1
    return label
  }
}
