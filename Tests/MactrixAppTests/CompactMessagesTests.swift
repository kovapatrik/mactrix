import AppKit
import MatrixRustSDK
import Testing

@testable import MactrixApp

@MainActor
struct CompactMessagesTests {
  private func textContent(edited: Bool) -> MsgLikeContent {
    MsgLikeContent(
      kind: .message(
        content: MessageContent(
          msgType: .text(content: TextMessageContent(body: "Hello", formatted: nil)),
          body: "Hello", isEdited: edited, mentions: nil)),
      inReplyTo: nil, threadRoot: nil, threadSummary: nil)
  }

  private func measure(compact: Bool, _ body: () -> CGFloat) -> CGFloat {
    let defaults = UserDefaults.standard
    let key = TimelineTypography.compactMessagesKey
    let originalCompact = defaults.object(forKey: key)
    let originalFontSize = defaults.object(forKey: "fontSize")
    defer {
      for (value, key) in [(originalCompact, key), (originalFontSize, "fontSize")] {
        if let value {
          defaults.set(value, forKey: key)
        } else {
          defaults.removeObject(forKey: key)
        }
      }
    }
    defaults.set(compact, forKey: key)
    defaults.set(13, forKey: "fontSize")
    return body()
  }

  @Test(arguments: [false, true])
  func singleLineMessagesUseTheDensityMinimumHeight(edited: Bool) {
    let row = MessageContentKind.text.makeRowView()
    let content = textContent(edited: edited)
    let height = {
      row.height(for: content, width: 400, replyDetails: nil, reactions: [], receiptCount: 0)
    }

    let regular = measure(compact: false, height)
    let compact = measure(compact: true, height)

    let minimum = { (density: TimelineDensity) in
      edited ? density.minimumEditedMessageHeight : density.minimumMessageHeight
    }
    #expect(regular == minimum(.regular))
    #expect(compact == minimum(.compact))
  }

  @Test func profileRowUsesTheDensityHeight() {
    #expect(
      measure(compact: false) { CGFloat(MessageProfileRowView.rowHeight) }
        == TimelineDensity.regular.profileRowHeight)
    #expect(
      measure(compact: true) { CGFloat(MessageProfileRowView.rowHeight) }
        == TimelineDensity.compact.profileRowHeight)
  }
}
