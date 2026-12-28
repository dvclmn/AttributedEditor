// Created by Dave Coleman on 28/12/2026.

import AppKit
import MarkdownParsing
import Testing
@testable import EditorCore
@testable import MarkdownHighlighter

struct MarkdownPipelineTests {
  @Test(arguments: ["👋", "👩🏽‍💻", "é", "e\u{301}", "\t", "\r", "\n", "\r\n"])
  func exactOffsets(prefix: String) throws {
    let source = prefix + "``SharedKey``"
    let runs = try MarkdownHighlighter().buildStyles(in: source)
    #expect(runs.contents(in: source) == ["``", "SharedKey", "``"])
    let body = try #require(runs.first { $0.role == .content })
    #expect(body.range == NSRange(location: prefix.utf16.count + 2, length: 9))
  }

  @Test(arguments: ["``one`two``", "```one``two```", "`**literal**`"])
  func wholeRunsOnly(example: String) throws {
    let source = "Example " + example
    let runs = try MarkdownHighlighter().buildStyles(in: source)
    #expect(runs.count == 3)
    #expect(runs.allSatisfy { $0.syntax == .inlineCode })
    #expect(runs.contents(in: source).joined() == example)
  }

  @Test
  func unmatchedTicksRemainPlain() throws {
    let runs = try MarkdownHighlighter().buildStyles(in: "``SharedKey`")
    #expect(runs.isEmpty)
  }

  @Test(arguments: ["\n", "\r", "\r\n"])
  func fenceOwnsItsBody(newline: String) throws {
    let body = ["# 👋", "**literal**", "`code`", "~~~", "```", ""].joined(separator: newline)
    let source = "  ````swift" + newline + body + "`````" + newline + "# Outside"
    let runs = try MarkdownHighlighter().buildStyles(in: source)
    #expect(runs.contents(in: source) == ["````", "swift", body, "`````", "#", "Outside"])
    #expect(runs.contains(.heading(level: 1)))
    #expect(!runs.contains(.inlineCode))
    #expect(!runs.contains(.bold))
  }

  @Test
  func removingClosingFenceChangesLaterBlocks() throws {
    let open = "~~~swift\nlet a = 1\n"
    let heading = "\n# Outside"
    let highlighter = MarkdownHighlighter()
    let closed = try highlighter.buildStyles(in: open + "~~~" + heading)
    #expect(closed.contains(.heading(level: 1)))
    let source = open + "~~" + heading
    let document = try MarkdownParser.parse(source)
    guard case let .fence(_, _, body, closing) = document.blocks.first else {
      Issue.record("Expected an unfinished fence")
      return
    }
    #expect(closing == nil)
    #expect(body.utf16.upperBound == source.utf16.count)
    #expect(document.blocks.count == 1)
  }

  @MainActor @Test
  func headingCompositionAndRemoval() async throws {
    let source = "# ``Sharing/AppStorageKey``"
    let spans = try await MarkdownHighlighter.analyse(source, syntax: Supported.default.syntax)
    let view = NSTextView(usingTextLayoutManager: true)
    let font = NSFont.systemFont(ofSize: 20)
    let defaults: [NSAttributedString.Key: Any] = [.font: font, .paragraphStyle: NSParagraphStyle.default]
    let resolver = ThemeResolver(theme: .standard, supported: .default)
    view.string = source
    view.applyStyles(spans, resolver: resolver, defaults: defaults)
    let storage = try #require(view.textContentStorage?.textStorage)
    let prefix = try #require(storage.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
    let body = try #require(storage.attribute(.font, at: 4, effectiveRange: nil) as? NSFont)
    #expect(abs(body.pointSize - font.pointSize * 1.4) < 0.01)
    #expect(body.pointSize == prefix.pointSize)
    #expect(body.fontDescriptor.symbolicTraits.contains(.bold))
    #expect(body.fontDescriptor.symbolicTraits.contains(.monoSpace))
    #expect(storage.attribute(.paragraphStyle, at: 4, effectiveRange: nil) != nil)
    view.string = "Plain"
    view.applyStyles([], resolver: resolver, defaults: defaults)
    let plain = try #require(storage.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
    #expect(plain.pointSize == font.pointSize)
  }

  @Test
  func localRulesRespectLiteralBoundaries() throws {
    let source = "**b** and *i* and `*literal*`"
    let runs = try MarkdownHighlighter().buildStyles(in: source)
    let italics = runs.filter { $0.syntax == .italic }
    #expect(italics.contents(in: source).sorted() == ["*", "*", "i"])
    #expect(runs.filter { $0.syntax == .bold }.count == 3)
    #expect(runs.filter { $0.syntax == .inlineCode }.count == 3)
  }

  @MainActor @Test
  func relativeScaleAndColour() async throws {
    let source = "# `x`"
    let spans = try await MarkdownHighlighter.analyse(source, syntax: Supported.default.syntax)
    let code = try #require(spans.first { $0.range.location == 3 })
    let base = NSFont.monospacedSystemFont(ofSize: 20, weight: .regular)
    var theme = MarkdownTheme.standard
    let token = StyleToken(colour: .brown, font: .monoSpace, fontScale: 0.98)
    theme.styleDefinitions[.inlineCode] = StyleRoles(values: [.content: token])
    let resolver = ThemeResolver(theme: theme, supported: .default)
    let attributes = resolver.attributes(for: code, using: base)
    let font = try #require(attributes[.font] as? NSFont)
    #expect(abs(font.pointSize - 20 * 1.4 * 0.98) < 0.01)
    #expect(attributes[.foregroundColor] as? NSColor == token.nsColour)
  }
}
