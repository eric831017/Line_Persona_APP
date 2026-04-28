import XCTest
@testable import LinePersonaApp

final class LineParserTests: XCTestCase {
    func testParsesTraditionalChineseExport() throws {
        let bundle = Bundle(for: type(of: self))
        let url = bundle.url(forResource: "sample_zh", withExtension: "txt")!
        let text = try String(contentsOf: url, encoding: .utf8)

        let parsed = try LineParser().parse(text: text)

        XCTAssertEqual(parsed.messages.count, 7)
        XCTAssertEqual(Set(parsed.candidateNames), Set(["小明", "我"]))

        let first = parsed.messages.first!
        XCTAssertEqual(first.sender, "小明")
        XCTAssertEqual(first.content, "新年快樂！")

        let calendar = Calendar(identifier: .gregorian)
        let comps = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: first.timestamp)
        XCTAssertEqual(comps.year, 2024)
        XCTAssertEqual(comps.month, 1)
        XCTAssertEqual(comps.day, 1)
        XCTAssertEqual(comps.hour, 10)
        XCTAssertEqual(comps.minute, 23)
    }

    func testHandlesPmTimes() throws {
        let text = """
        2024/01/02（二）
        下午02:30\t我\t好啊
        """
        let parsed = try LineParser().parse(text: text)
        let comps = Calendar(identifier: .gregorian)
            .dateComponents([.hour, .minute], from: parsed.messages[0].timestamp)
        XCTAssertEqual(comps.hour, 14)
        XCTAssertEqual(comps.minute, 30)
    }

    func testMultilineMessageContinuation() throws {
        let text = """
        2024/01/01（一）
        上午10:23\t小明\t第一行
        第二行
        第三行
        上午10:24\t我\t收到
        """
        let parsed = try LineParser().parse(text: text)
        XCTAssertEqual(parsed.messages.count, 2)
        XCTAssertEqual(parsed.messages[0].content, "第一行\n第二行\n第三行")
    }

    func testSamplingReturnsAllWhenSmall() throws {
        let parser = LineParser()
        let messages = (0..<10).map {
            LineMessage(timestamp: .now, sender: "A", content: "\($0)")
        }
        let conversation = ParsedConversation(messages: messages, candidateNames: ["A"])
        XCTAssertEqual(parser.sample(conversation, windowSize: 100).count, 10)
    }

    func testSamplingTakesEarlyMiddleRecent() throws {
        let parser = LineParser()
        let messages = (0..<1000).map {
            LineMessage(timestamp: .now, sender: "A", content: "\($0)")
        }
        let conversation = ParsedConversation(messages: messages, candidateNames: ["A"])
        let sampled = parser.sample(conversation, windowSize: 100)
        XCTAssertEqual(sampled.count, 300)
        XCTAssertEqual(sampled.first?.content, "0")
        XCTAssertEqual(sampled.last?.content, "999")
    }

    func testEmptyTranscriptThrows() {
        XCTAssertThrowsError(try LineParser().parse(text: ""))
    }
}
