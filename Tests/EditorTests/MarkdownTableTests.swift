// Created by Dave Coleman on 30/12/2026.

import AppKit
import MarkdownParsing
import Testing
@testable import MarkdownHighlighter

struct MarkdownTableTests {
  @Test(arguments: ["\n", "\r\n", "\r"])
  func sourceRangesAndLiteralPipes(newline: String) throws {
    let source = [
      "👩🏽‍💻", "~~~", "| Fake |", "|---|", "~~~", "",
      "Name | Price", ":--- | ---:", #"A\|B | 1.50"#, "| `a|b` | |", "", "End",
    ].joined(separator: newline)
    let tables = try MarkdownTable.tables(in: source)
    #expect(tables.count == 1)
    let table = try #require(tables.first)
    #expect(table.alignments == [.leading, .trailing])
    #expect(table.rows.count == 2)
    #expect(table.rows.first?.cells.first?.text == #"A\|B"#)
    let last = try #require(table.rows.last)
    #expect(last.pipes.count == 3)
    #expect(last.cells.last?.text == "")
    let cell = try #require(last.cells.first)
    #expect((source as NSString).substring(with: cell.content) == "`a|b`")
  }

  @Test
  func noGuessingDuringEdits() throws {
    let source = "| a | b |\n|--|--|\n| only one |"
    let table = try #require(try MarkdownTable.tables(in: source).first)
    #expect(table.alignmentEdits(in: source) == nil)
    #expect(try MarkdownTable.tables(in: "a|b\n|---|").isEmpty)
    #expect(try MarkdownTable.tables(in: "a|b\nordinary prose").isEmpty)
    #expect(try MarkdownTable.tables(in: "~~~\na|b\n---|---").isEmpty)
  }

  @Test
  func alignAndAppendPreservesSourceAndIsIdempotent() throws {
    let source = "👋\r\nItem|Price\r\n---|---:\r\nApples|4.50\r\nBread|?\r\n\r\nEnd"
    let table = try #require(try MarkdownTable.tables(in: source).first)
    let edits = try #require(table.alignmentEdits(in: source, appendingRow: true))
    let copy = NSMutableString(string: source)
    for edit in edits.reversed() { copy.replaceCharacters(in: edit.range, with: edit.replacement) }
    let aligned = copy as String
    #expect(aligned == [
      "👋", "| Item   | Price |", "|--------|------:|", "| Apples |  4.50 |",
      "| Bread  |     ? |", "|        |       |", "", "End",
    ].joined(separator: "\r\n"))
    let updated = try #require(try MarkdownTable.tables(in: aligned).first)
    #expect(updated.alignmentEdits(in: aligned)?.isEmpty == true)
  }

  @Test
  func navigationSkipsSeparator() throws {
    let source = "| A | B |\n|:---:|---|\n| C | D |"
    let table = try #require(try MarkdownTable.tables(in: source).first)
    let b = MarkdownTable.Position(row: 0, column: 1)
    let c = MarkdownTable.Position(row: 1, column: 0)
    #expect(table.position(containing: NSRange(location: 6, length: 1)) == b)
    #expect(table.moving(b, .next) == c)
    #expect(table.moving(c, .previous) == b)
    #expect(table.moving(b, .right) == nil)
    #expect(table.moving(c, .up) == .init(row: 0, column: 0))
    #expect(table.moving(b, .down) == .init(row: 1, column: 1))
    #expect(table.position(containing: table.separator.range) == nil)
  }

  @MainActor @Test
  func proportionalBodyWithMonospacedCodeAndTables() async throws {
    let source = "# ``Title``\n~~~swift\nlet x = 1\n~~~\n| A | B |\n|---|---|\n| **bold** | `code` |"
    let base = try #require(NSFont(name: "Georgia", size: 20))
    let fixed = try #require(NSFont(name: "Menlo-Regular", size: 15))
    var theme = MarkdownTheme.standard
    let token = StyleToken(colour: .brown, typeface: .monospaced, fontScale: 0.95)
    theme.styleDefinitions[.inlineCode] = StyleRoles(values: [.content: token])
    let resolver = ThemeResolver(theme: theme, supported: .default, monospacedFont: fixed)
    let (spans, tables) = try await MarkdownHighlighter.analysis(source, syntax: Supported.default.syntax)
    func font(at offset: Int) throws -> NSFont {
      let span = try #require(spans.first { NSLocationInRange(offset, $0.range) })
      return try #require(resolver.attributes(for: span, using: base)[.font] as? NSFont)
    }
    let title = try font(at: 4)
    #expect(title.isFixedPitch)
    #expect(title.fontDescriptor.symbolicTraits.contains(.bold))
    #expect(abs(title.pointSize - 26.6) < 0.01)
    for word in ["~~~", "swift", "let x"] {
      let face = try font(at: (source as NSString).range(of: word).location)
      #expect(face.familyName == fixed.familyName)
      #expect(face.pointSize == 20)
    }
    let table = try #require(tables.first)
    for row in [table.header, table.separator] + table.rows {
      for offset in row.range.location..<row.range.upperBound {
        let face = try font(at: offset)
        #expect(face.fontName == fixed.fontName)
        #expect(face.pointSize == 20)
        let narrow = ("iiii" as NSString).size(withAttributes: [.font: face]).width
        let wide = ("WWWW" as NSString).size(withAttributes: [.font: face]).width
        #expect(abs(narrow - wide) < 0.01)
      }
    }
  }
}
