import Foundation
import MatrixRustSDK
import Testing

@testable import MatrixIntegration

struct LatestEventPreviewTests {
  private let timestamp: Timestamp = 1_800_000_000_000
  private let sender = "@alice:example.org"

  private func ready(_ name: String?, ambiguous: Bool = false) -> ProfileDetails {
    .ready(
      displayName: name, displayNameAmbiguous: ambiguous, avatarUrl: nil, status: nil, call: nil)
  }

  private func remote(profile: ProfileDetails, isOwn: Bool = false) -> LatestEventValue {
    .remote(
      timestamp: timestamp, sender: sender, isOwn: isOwn, profile: profile, content: .callInvite)
  }

  private func local(state: LatestEventValueLocalState) -> LatestEventValue {
    .local(
      timestamp: timestamp, sender: sender, profile: ready("Alice"), content: .callInvite,
      state: state)
  }

  @Test func noEventOrInviteHasNoPreview() {
    #expect(LatestEventValue.none.messagePreview == nil)
    #expect(
      LatestEventValue.remoteInvite(inviter: sender, inviterProfile: ready("Alice"))
        .messagePreview == nil)
  }

  @Test func remoteEventMapsItsFields() throws {
    let preview = try #require(remote(profile: ready("Alice")).messagePreview)
    #expect(preview.senderName == "Alice")
    #expect(!preview.isOwn)
    #expect(!preview.isFailed)
    #expect(preview.text == TimelineItemContent.callInvite.userInterfaceText)
    #expect(preview.date == Date(timeIntervalSince1970: 1_800_000_000))
  }

  @Test func remoteEventKeepsIsOwn() {
    #expect(remote(profile: ready("Alice"), isOwn: true).messagePreview?.isOwn == true)
  }

  @Test(arguments: [
    ProfileDetails.ready(
      displayName: nil, displayNameAmbiguous: false, avatarUrl: nil, status: nil, call: nil),
    .pending, .unavailable, .error(message: "boom"),
  ])
  func missingDisplayNameFallsBackToTheUserID(profile: ProfileDetails) {
    #expect(remote(profile: profile).messagePreview?.senderName == sender)
  }

  @Test func ambiguousDisplayNameAddsTheUserID() {
    #expect(
      remote(profile: ready("Alice", ambiguous: true)).messagePreview?.senderName
        == "Alice (\(sender))")
  }

  @Test(arguments: [LatestEventValueLocalState.isSending, .hasBeenSent])
  func localEventIsOwnAndNotFailed(state: LatestEventValueLocalState) throws {
    let preview = try #require(local(state: state).messagePreview)
    #expect(preview.isOwn)
    #expect(!preview.isFailed)
  }

  @Test func unsendableLocalEventIsFailed() {
    #expect(local(state: .cannotBeSent).messagePreview?.isFailed == true)
  }

  private let html = FormattedBody(format: .html, body: "<p>formatted</p>")

  private func text(of content: TimelineItemContent) -> String? {
    LatestEventValue.remote(
      timestamp: timestamp, sender: sender, isOwn: false, profile: ready("Alice"), content: content
    ).messagePreview?.text
  }

  private func message(_ type: MessageType, body: String) -> TimelineItemContent {
    .msgLike(
      content: MsgLikeContent(
        kind: .message(
          content: MessageContent(msgType: type, body: body, isEdited: false, mentions: nil)),
        inReplyTo: nil, threadRoot: nil, threadSummary: nil))
  }

  private func textMessage(_ body: String, formatted: FormattedBody?) -> TimelineItemContent {
    message(.text(content: TextMessageContent(body: body, formatted: formatted)), body: body)
  }

  private func fileMessage(caption: String?, formatted: FormattedBody? = nil) throws
    -> TimelineItemContent
  {
    let source = try MediaSource.fromUrl(url: "mxc://example.org/file")
    return message(
      .file(
        content: FileMessageContent(
          filename: "__init__.py", caption: caption, formattedCaption: formatted, source: source,
          info: nil)),
      body: caption ?? "__init__.py")
  }

  @Test(arguments: [
    ("**bold** text", "bold text"),
    ("_italic_ and `code`", "italic and code"),
    ("[a link](https://example.org)", "a link"),
    ("line one\n**line** two", "line one line two"),
    ("# Title\n\n- one\n- two\n\n> quote", "Title\none\ntwo\nquote"),
    ("```swift\nlet a = 1\n```", "let a = 1"),
    ("![cat](https://example.org/c.png)", "cat"),
  ])
  func formattedMessagesLoseTheirMarkdown(body: String, expected: String) {
    #expect(text(of: textMessage(body, formatted: html)) == expected)
  }

  @Test(arguments: ["![](https://example.org/c.png)", "[](https://example.org)"])
  func markdownWithoutVisibleTextStaysRaw(body: String) {
    #expect(text(of: textMessage(body, formatted: html)) == body)
  }

  @Test(arguments: ["2*3*4 = 24", "see __init__.py", #"C:\*dir\_x"#, "a&amp;b"])
  func plainMessagesStayVerbatim(body: String) {
    #expect(text(of: textMessage(body, formatted: nil)) == body)
    let unknown = FormattedBody(format: .unknown(format: "other"), body: body)
    #expect(text(of: textMessage(body, formatted: unknown)) == body)
  }

  @Test func membershipTextKeepsTheUserID() {
    let content = TimelineItemContent.roomMembership(
      userId: "@_irc_bob_:example.org", userDisplayName: nil, change: .banned, reason: nil)
    #expect(text(of: content) == content.userInterfaceText)
  }

  @Test func captionsLoseMarkdownButFilenamesDoNot() throws {
    #expect(text(of: try fileMessage(caption: nil)) == "__init__.py")
    #expect(text(of: try fileMessage(caption: "# **new** file")) == "# new file")
    #expect(text(of: try fileMessage(caption: "# **new** file", formatted: html)) == "new file")
  }
}
