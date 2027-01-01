// Created by Dave Coleman on 1/1/2027.

import Foundation
import MarkdownHighlighter
import Testing
@testable import EditorCore

struct EditorInspectionTests {
  @Test
  func visibleSpansRespectUTF16AndHalfOpenBoundaries() async throws {
    let source = "# 👋 `x`\r\nplain"
    let result = try await MarkdownHighlighter.snapshot(source, syntax: Supported.default.syntax)
    let target = (source as NSString).range(of: "x")
    let matches = result.spans.overlapping(target)
    let content = try #require(matches.first)
    #expect(matches.count == 1)
    #expect(content.range == target)
    #expect(content.layerNames == ["Heading 1 · Content", "Inline code · Content"])
    #expect(result.spans.overlapping(NSRange(location: target.location, length: 0)).isEmpty)
    #expect(result.spans.overlapping((source as NSString).range(of: "plain")).isEmpty)
    for offset in 0...source.utf16.count {
      let range = NSRange(location: offset, length: 2)
      let expected = result.spans.filter { NSIntersectionRange($0.range, range).length > 0 }
      #expect(result.spans.overlapping(range).map(\.range) == expected.map(\.range))
    }
  }
}
