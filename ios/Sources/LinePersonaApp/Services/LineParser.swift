import Foundation

struct LineMessage: Hashable, Sendable {
    let timestamp: Date
    let sender: String
    let content: String
}

struct ParsedConversation: Sendable {
    let messages: [LineMessage]
    let candidateNames: [String]
}

enum LineParserError: Error {
    case emptyTranscript
    case unrecognizedFormat
}

/// Parses the `.txt` export produced by LINE's "Send chat history" feature.
///
/// Tolerates the three common locale variants (zh-Hant, ja, en) and the two
/// common time formats (12-hour with `上午/下午/AM/PM`, 24-hour `HH:mm`).
struct LineParser {
    private static let dateRegex = /^(\d{4})[\/.](\d{1,2})[\/.](\d{1,2})(?:\s*[（(].+?[)）])?\s*$/
    private static let messageRegex = /^(?<time>(?:上午|下午|AM|PM|午前|午後)?\s*\d{1,2}:\d{2})\t(?<sender>[^\t]+)\t(?<body>.*)$/

    func parse(text: String) throws -> ParsedConversation {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { String($0).trimmingCharacters(in: ["\r"]) }
        guard !lines.isEmpty else { throw LineParserError.emptyTranscript }

        var currentDate: DateComponents?
        var messages: [LineMessage] = []
        var senderCounts: [String: Int] = [:]

        for raw in lines {
            if raw.isEmpty { continue }

            if let match = try? Self.dateRegex.wholeMatch(in: raw) {
                var comp = DateComponents()
                comp.year = Int(match.1)
                comp.month = Int(match.2)
                comp.day = Int(match.3)
                currentDate = comp
                continue
            }

            if let match = try? Self.messageRegex.wholeMatch(in: raw),
               let date = currentDate,
               let timestamp = Self.combine(date: date, time: String(match.time)) {
                let sender = String(match.sender).trimmingCharacters(in: .whitespaces)
                let body = String(match.body)
                messages.append(LineMessage(timestamp: timestamp, sender: sender, content: body))
                senderCounts[sender, default: 0] += 1
                continue
            }

            // Continuation of previous multi-line message.
            if var last = messages.last {
                last = LineMessage(
                    timestamp: last.timestamp,
                    sender: last.sender,
                    content: last.content + "\n" + raw
                )
                messages.removeLast()
                messages.append(last)
            }
        }

        guard !messages.isEmpty else { throw LineParserError.unrecognizedFormat }

        let candidates = senderCounts
            .sorted { $0.value > $1.value }
            .prefix(2)
            .map(\.key)

        return ParsedConversation(messages: messages, candidateNames: Array(candidates))
    }

    /// Returns three windows (early / middle / recent) of `windowSize` messages
    /// each, used to keep distillation cost bounded while preserving signal
    /// across the lifespan of the conversation.
    func sample(_ conversation: ParsedConversation, windowSize: Int = 100) -> [LineMessage] {
        let all = conversation.messages
        guard all.count > windowSize * 3 else { return all }
        let early = Array(all.prefix(windowSize))
        let recent = Array(all.suffix(windowSize))
        let mid = all.count / 2
        let middle = Array(all[(mid - windowSize / 2)..<(mid + windowSize / 2)])
        return early + middle + recent
    }

    private static func combine(date: DateComponents, time: String) -> Date? {
        let trimmed = time.trimmingCharacters(in: .whitespaces)
        var hour: Int = 0
        var minute: Int = 0
        var addNoon = false

        var stripped = trimmed
        for marker in ["上午", "AM", "午前"] where stripped.hasPrefix(marker) {
            stripped.removeFirst(marker.count)
        }
        for marker in ["下午", "PM", "午後"] where stripped.hasPrefix(marker) {
            stripped.removeFirst(marker.count)
            addNoon = true
        }
        stripped = stripped.trimmingCharacters(in: .whitespaces)

        let parts = stripped.split(separator: ":")
        guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]) else { return nil }
        hour = h
        minute = m
        if addNoon, hour < 12 { hour += 12 }
        if !addNoon, hour == 12, trimmed.contains("上午") || trimmed.contains("AM") || trimmed.contains("午前") {
            hour = 0
        }

        var comp = date
        comp.hour = hour
        comp.minute = minute
        return Calendar(identifier: .gregorian).date(from: comp)
    }
}
