import UIKit
import UniformTypeIdentifiers

/// "Share to My DayTender": a small, calm sheet. Whatever you share waits in an
/// App Group until you open My DayTender, where it opens in Quick Add for your yes.
final class ShareViewController: UIViewController {
    private let groupID = "group.com.jwee.mydaytender"
    private let forest = UIColor(red: 0x1f/255, green: 0x3a/255, blue: 0x2e/255, alpha: 1)
    private let paper = UIColor(red: 0xf8/255, green: 0xf7/255, blue: 0xf3/255, alpha: 1)
    private let ink = UIColor(red: 0x1d/255, green: 0x21/255, blue: 0x1e/255, alpha: 1)
    private let mut = UIColor(red: 0x5f/255, green: 0x66/255, blue: 0x5f/255, alpha: 1)

    private let card = UIView()
    private let textView = UITextView()
    private let addButton = UIButton(type: .system)
    private let note = UILabel()
    private var sharedText = ""
    private var sharedURL = ""

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.28)
        buildCard()
        loadShared()
    }

    private func buildCard() {
        card.backgroundColor = paper
        card.layer.cornerRadius = 24
        card.layer.cornerCurve = .continuous
        card.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(card)

        let title = UILabel()
        title.text = "Add to My DayTender"
        title.font = UIFont(name: "Georgia-Bold", size: 22) ?? .systemFont(ofSize: 22, weight: .semibold)
        title.textColor = ink

        note.text = "It will wait in Quick Add. When you open My DayTender, you choose where it goes."
        note.font = .systemFont(ofSize: 15)
        note.textColor = mut
        note.numberOfLines = 0

        textView.font = .systemFont(ofSize: 17)
        textView.textColor = ink
        textView.backgroundColor = .white
        textView.layer.cornerRadius = 14
        textView.layer.borderWidth = 1
        textView.layer.borderColor = UIColor(red: 0xe6/255, green: 0xe3/255, blue: 0xdc/255, alpha: 1).cgColor
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
        textView.heightAnchor.constraint(equalToConstant: 130).isActive = true

        let cancel = UIButton(type: .system)
        cancel.setTitle("Cancel", for: .normal)
        cancel.setTitleColor(forest, for: .normal)
        cancel.titleLabel?.font = .systemFont(ofSize: 17)
        cancel.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)

        addButton.setTitle("Add", for: .normal)
        addButton.setTitleColor(.white, for: .normal)
        addButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        addButton.backgroundColor = forest
        addButton.layer.cornerRadius = 14
        addButton.contentEdgeInsets = UIEdgeInsets(top: 12, left: 28, bottom: 12, right: 28)
        addButton.addTarget(self, action: #selector(addTapped), for: .touchUpInside)

        let buttons = UIStackView(arrangedSubviews: [cancel, UIView(), addButton])
        buttons.axis = .horizontal
        buttons.alignment = .center

        let stack = UIStackView(arrangedSubviews: [title, note, textView, buttons])
        stack.axis = .vertical
        stack.spacing = 14
        stack.setCustomSpacing(18, after: textView)
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)

        NSLayoutConstraint.activate([
            card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -40),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 22),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -20),
        ])
    }

    private func loadShared() {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else { return }
        let group = DispatchGroup()
        for item in items {
            if let t = item.attributedContentText?.string, !t.isEmpty { sharedText = t }
            for provider in item.attachments ?? [] {
                if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                    group.enter()
                    provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { [weak self] data, _ in
                        if let u = data as? URL { self?.sharedURL = u.absoluteString }
                        group.leave()
                    }
                }
                if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                    group.enter()
                    provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { [weak self] data, _ in
                        if let s = data as? String { self?.sharedText = s }
                        group.leave()
                    }
                }
            }
        }
        group.notify(queue: .main) { [weak self] in
            guard let self else { return }
            let text = self.sharedText.trimmingCharacters(in: .whitespacesAndNewlines)
            let host = URL(string: self.sharedURL)?.host?.lowercased() ?? ""
            let aiHosts = ["chatgpt.com", "chat.openai.com", "claude.ai", "gemini.google.com", "copilot.microsoft.com", "perplexity.ai"]
            let isAIChatLink = aiHosts.contains { host == $0 || host.hasSuffix("." + $0) }
            if isAIChatLink && (text.isEmpty || text == self.sharedURL) {
                // AI apps often share a link to the chat, not the words. Ask for the words instead.
                self.note.text = "This app shared a link to your chat, not its words. Go back, press and hold the reply, choose Copy, then paste it here."
                self.textView.text = ""
            } else {
                let parts = [text, self.sharedURL].filter { !$0.isEmpty }
                var seen = Set<String>()
                self.textView.text = parts.filter { p in !parts.contains { $0 != p && $0.contains(p) } && seen.insert(p).inserted }.joined(separator: " ")
            }
            self.textView.becomeFirstResponder()
        }
    }

    @objc private func addTapped() {
        let text = (textView.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let defaults = UserDefaults(suiteName: groupID) else { cancelTapped(); return }
        var queue = defaults.array(forKey: "dtShared") as? [[String: String]] ?? []
        queue.append(["text": String(text.prefix(4000)), "at": ISO8601DateFormatter().string(from: Date())])
        defaults.set(Array(queue.suffix(20)), forKey: "dtShared")
        addButton.setTitle("Waiting in My DayTender ✓", for: .normal)
        addButton.isEnabled = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        }
    }

    @objc private func cancelTapped() {
        extensionContext?.cancelRequest(withError: NSError(domain: "com.jwee.mydaytender.share", code: 0))
    }
}
