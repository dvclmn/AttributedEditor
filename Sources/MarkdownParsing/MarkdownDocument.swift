// Created by Dave Coleman on 28/12/2026.

import Foundation

/// Half-open UTF-16 offsets in the exact source snapshot used for parsing.
package struct SourceRange: Equatable, Sendable {
  package let utf16: NSRange

  package init(_ bounds: Range<String.Index>, in source: String) {
    utf16 = NSRange(bounds, in: source)
  }
}

package struct MarkdownDocument: Sendable {
  package let source: String
  package let blocks: [Block]

  package enum Block: Sendable {
    case line(heading: SourceRange?, content: SourceRange, code: [CodeSpan])
    case table(MarkdownTable)
    case fence(opening: SourceRange, info: SourceRange, body: SourceRange, closing: SourceRange?)
  }

  package struct CodeSpan: Sendable {
    package let opening: SourceRange
    package let body: SourceRange
    package let closing: SourceRange
  }
}
