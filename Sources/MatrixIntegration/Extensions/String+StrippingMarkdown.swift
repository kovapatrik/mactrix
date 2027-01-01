import Foundation
import OSLog

extension String {
  /// The text markdown would display, with one line per block.
  /// Returns the original when parsing fails or nothing visible is left.
  func strippingMarkdown(
    syntax: AttributedString.MarkdownParsingOptions.InterpretedSyntax = .full
  ) -> String {
    let parsed: AttributedString
    do {
      parsed = try AttributedString(markdown: self, options: .init(interpretedSyntax: syntax))
    } catch {
      Logger.sidebarRoom.error("Failed to parse message preview markdown: \(error)")
      return self
    }
    let text = parsed.runs[\.presentationIntent]
      .map { String(parsed[$0.1].characters) }
      .joined(separator: "\n")
      // Images without alt text parse to an object replacement character.
      .replacingOccurrences(of: "\u{FFFC}", with: "")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    return text.isEmpty ? self : text
  }
}
