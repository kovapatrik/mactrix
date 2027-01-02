import AppKit

/// Shared metrics for both timeline rendering and row measurement.
@MainActor
enum TimelineTypography {
  static let compactMessagesKey = "timelineCompactMessages"

  static var fontSize: CGFloat {
    CGFloat(UserDefaults.standard.object(forKey: "fontSize") as? Int ?? 13)
  }

  static var isCompact: Bool {
    UserDefaults.standard.bool(forKey: compactMessagesKey)
  }

  static var density: TimelineDensity { isCompact ? .compact : .regular }

  static var timestampColumnWidth: CGFloat { scaled(48) }

  static func scaled(_ size: CGFloat) -> CGFloat {
    size * fontSize / 13
  }
}

/// Vertical metrics of message rows, before font scaling.
struct TimelineDensity: Equatable {
  /// Space above and below a message's content.
  let messagePadding: CGFloat
  /// Gap between a message and its reply preview, thread summary, reactions and receipts.
  let sectionSpacing: CGFloat
  let minimumMessageHeight: CGFloat
  let minimumEditedMessageHeight: CGFloat
  let profileAvatarSize: CGFloat
  let profileRowHeight: CGFloat

  static let regular = TimelineDensity(
    messagePadding: 4, sectionSpacing: 10, minimumMessageHeight: 28,
    minimumEditedMessageHeight: 40, profileAvatarSize: 32, profileRowHeight: 32)

  static let compact = TimelineDensity(
    messagePadding: 1, sectionSpacing: 4, minimumMessageHeight: 20,
    minimumEditedMessageHeight: 32, profileAvatarSize: 24, profileRowHeight: 26)
}
