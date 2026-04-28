import UIKit
import UniformTypeIdentifiers
import Social

/// Receives a `.txt` from LINE's share sheet, drops it into the App Group
/// container, then asks the system to launch the host app to finish the
/// import flow. Keeps logic intentionally thin — parsing happens in the host.
final class ShareViewController: SLComposeServiceViewController {

    override func isContentValid() -> Bool { true }

    override func didSelectPost() {
        guard
            let item = extensionContext?.inputItems.first as? NSExtensionItem,
            let attachments = item.attachments
        else {
            complete()
            return
        }

        let textType = UTType.plainText.identifier
        let fileType = UTType.fileURL.identifier
        let group = DispatchGroup()
        var collected: String?

        for provider in attachments {
            if provider.hasItemConformingToTypeIdentifier(fileType) {
                group.enter()
                provider.loadItem(forTypeIdentifier: fileType) { item, _ in
                    defer { group.leave() }
                    if let url = item as? URL,
                       let contents = try? String(contentsOf: url, encoding: .utf8) {
                        collected = contents
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier(textType) {
                group.enter()
                provider.loadItem(forTypeIdentifier: textType) { item, _ in
                    defer { group.leave() }
                    if let text = item as? String { collected = text }
                }
            }
        }

        group.notify(queue: .main) { [weak self] in
            self?.persistAndOpen(text: collected)
        }
    }

    override func configurationItems() -> [Any]! { [] }

    private func persistAndOpen(text: String?) {
        guard let text else { complete(); return }

        var candidates: [String] = []
        if let parsed = try? LineParser().parse(text: text) {
            candidates = parsed.candidateNames
        }
        let payload = InboxPayload(receivedAt: .now, rawText: text, candidateNames: candidates)
        try? InboxBridge.write(payload)

        // Open host app via universal scheme. Host registers `linepersona://`.
        if let url = URL(string: "linepersona://import") {
            openURL(url)
        }
        complete()
    }

    private func complete() {
        extensionContext?.completeRequest(returningItems: nil)
    }

    @objc private func openURL(_ url: URL) -> Bool {
        var responder: UIResponder? = self
        while let r = responder {
            if let app = r as? UIApplication {
                app.open(url, options: [:], completionHandler: nil)
                return true
            }
            responder = r.next
        }
        return false
    }
}
