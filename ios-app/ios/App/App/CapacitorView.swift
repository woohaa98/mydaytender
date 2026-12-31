import SwiftUI
import Capacitor

public struct CapacitorView: UIViewControllerRepresentable {
    public func makeUIViewController(context: Context) -> CAPBridgeViewController {
        DTBridgeViewController()
    }

    public func updateUIViewController(_ vc: CAPBridgeViewController, context: Context) {}
}

/// Hands anything saved by the Share to My DayTender extension to the web app,
/// which opens it in Quick Add. Nothing is saved to your planner without your yes.
final class DTBridgeViewController: CAPBridgeViewController {
    private let groupID = "group.com.jwee.mydaytender"
    private var observer: NSObjectProtocol?
    private var tries = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        observer = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.tries = 0
            self?.deliverShared()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in self?.deliverShared() }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    private func deliverShared() {
        guard let defaults = UserDefaults(suiteName: groupID),
              let items = defaults.array(forKey: "dtShared") as? [[String: String]], !items.isEmpty,
              let webView = webView,
              let data = try? JSONSerialization.data(withJSONObject: items),
              let json = String(data: data, encoding: .utf8) else { return }
        webView.evaluateJavaScript("window.dtShared ? (window.dtShared(\(json)), 'ok') : 'wait'") { [weak self] result, _ in
            guard let self else { return }
            if (result as? String) == "ok" {
                defaults.removeObject(forKey: "dtShared")
            } else if self.tries < 10 {
                self.tries += 1
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.deliverShared() }
            }
        }
    }
}
