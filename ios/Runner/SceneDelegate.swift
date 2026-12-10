import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  private static let privacyViewTag = 0x5249544D

  // Zakrije vsebino v predogledu opravil (vedno, ne glede na zaklep).
  override func sceneWillResignActive(_ scene: UIScene) {
    super.sceneWillResignActive(scene)
    guard let window = window, window.viewWithTag(Self.privacyViewTag) == nil else { return }
    let cover = UIView(frame: window.bounds)
    cover.tag = Self.privacyViewTag
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    cover.backgroundColor = UIColor(red: 0x1E / 255.0, green: 0x1B / 255.0, blue: 0x2E / 255.0, alpha: 1)
    let config = UIImage.SymbolConfiguration(pointSize: 64, weight: .regular)
    let icon = UIImageView(image: UIImage(systemName: "moon.fill", withConfiguration: config))
    icon.tintColor = UIColor(red: 0xE5 / 255.0, green: 0x8F / 255.0, blue: 0x7B / 255.0, alpha: 1)
    icon.translatesAutoresizingMaskIntoConstraints = false
    cover.addSubview(icon)
    NSLayoutConstraint.activate([
      icon.centerXAnchor.constraint(equalTo: cover.centerXAnchor),
      icon.centerYAnchor.constraint(equalTo: cover.centerYAnchor),
    ])
    window.addSubview(cover)
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    window?.viewWithTag(Self.privacyViewTag)?.removeFromSuperview()
  }
}
