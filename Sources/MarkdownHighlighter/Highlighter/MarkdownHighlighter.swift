// Created by Dave Coleman on 15/11/2025.

import Foundation
import MarkdownParsing

package final class MarkdownHighlighter {
  package var supported: Supported = .default

  package init() {}

  package func buildStyles(in text: String, isDebugging: Bool = false) throws -> MarkdownRuns {
    let runs = try Self.highlight(MarkdownParser.parse(text), syntax: supported.syntax)
    if isDebugging { print(runs.debugPreview(in: text)) }
    return runs
  }

  @concurrent
  package static func analyse(_ source: String, syntax: [Markdown.Syntax]) async throws -> [StyleSpan] {
    try await analysis(source, syntax: syntax).spans
  }

  @concurrent
  package static func analysis(
    _ source: String, syntax: [Markdown.Syntax]
  ) async throws -> (spans: [StyleSpan], tables: [MarkdownTable]) {
    let result = try await snapshot(source, syntax: syntax)
    return (result.spans, result.tables)
  }

  package struct Snapshot: Sendable {
    package let document: MarkdownDocument
    package let spans: [StyleSpan]
    package let tables: [MarkdownTable]
  }

  @concurrent
  package static func snapshot(_ source: String, syntax: [Markdown.Syntax]) async throws -> Snapshot {
    let document = try MarkdownParser.parse(source)
    return Snapshot(
      document: document,
      spans: try StyleSpan.compose(highlight(document, syntax: syntax)),
      tables: document.tables
    )
  }

  /// The parser always recognises literal regions, even when their colour is disabled.
  static func highlight(_ document: MarkdownDocument, syntax: [Markdown.Syntax]) throws -> MarkdownRuns {
    let source = document.source
    let enabled = Set(syntax)
    let patterns = syntax.compactMap { kind -> (Markdown.Syntax, Regex<AnyRegexOutput>)? in
      switch kind {
        case .heading, .inlineCode, .codeBlock: return nil
        default: return kind.pattern.map { (kind, $0) }
      }
    }
    var runs: MarkdownRuns = []
    func emit(_ kind: Markdown.Syntax, _ fragment: Fragment, _ range: SourceRange) {
      guard enabled.contains(kind), range.utf16.length > 0 else { return }
      runs.append(.init(syntax: kind, fragment: fragment, range: range.utf16))
    }

    // Existing local rules only see the gaps between literal spans.
    func inlineRules(_ bounds: Range<Int>) throws {
      guard !bounds.isEmpty, let indices = Range(NSRange(bounds), in: source) else { return }
      let text = source[indices]
      for (kind, pattern) in patterns {
        for match in text.matches(of: pattern) {
          // A single delimiter inside a bold pair cannot also open emphasis.
          if kind == .italic, match.range.lowerBound > text.startIndex,
            text[text.index(before: match.range.lowerBound)] == text[match.range.lowerBound] {
            continue
          }
          guard let fragments = try kind.regexShape.fragmentRanges(for: kind, from: match) else { continue }
          for (fragment, range) in fragments {
            emit(kind, fragment, SourceRange(range, in: source))
          }
        }
      }
    }

    func inlineContent(_ bounds: NSRange, _ code: [MarkdownDocument.CodeSpan]) throws {
      var cursor = bounds.location
      for span in code {
        try inlineRules(cursor..<span.opening.utf16.location)
        emit(.inlineCode, .leading, span.opening)
        emit(.inlineCode, .content, span.body)
        emit(.inlineCode, .trailing, span.closing)
        cursor = span.closing.utf16.upperBound
      }
      try inlineRules(cursor..<bounds.upperBound)
    }

    for block in document.blocks {
      try Task.checkCancellation()
      switch block {
        case let .fence(opening, info, body, closing):
          emit(.codeBlock, .leading, opening)
          emit(.codeBlock, .metadata(.languageHint), info)
          emit(.codeBlock, .content(.code), body)
          if let closing { emit(.codeBlock, .trailing, closing) }

        case let .line(heading, content, code):
          if let heading {
            let kind = Markdown.Syntax.heading(level: heading.utf16.length)
            emit(kind, .prefix, heading)
            emit(kind, .content, content)
          }
          try inlineContent(content.utf16, code)
        case .table(let table):
          func tableRun(_ fragment: Fragment, _ range: NSRange) {
            guard enabled.contains(.table), range.length > 0 else { return }
            runs.append(.init(syntax: .table, fragment: fragment, range: range))
          }
          tableRun(.metadata(), table.separator.range)
          for row in [table.header] + table.rows {
            try Task.checkCancellation()
            tableRun(.content, row.range)
            for pipe in row.pipes { tableRun(.leading, pipe) }
            for cell in row.cells { try inlineContent(cell.content, cell.code) }
          }
      }
    }
    return runs
  }
}
