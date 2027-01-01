// Created by Dave Coleman on 30/12/2026.

import Foundation

/// A read-only view into a single Markdown snapshot. All ranges use UTF-16.
public struct MarkdownTable: Sendable {
  public enum Alignment: Sendable, Equatable {
    case unspecified, leading, centre, trailing
  }

  public struct Cell: Sendable {
    public let range: NSRange
    public let content: NSRange
    public let text: Substring
    package let code: [MarkdownDocument.CodeSpan]
  }

  public struct Row: Sendable {
    public let range: NSRange
    public let cells: [Cell]
    public let pipes: [NSRange]
  }

  public let header: Row
  public let separator: Row
  public let rows: [Row]
  public let alignments: [Alignment]

  public var range: NSRange {
    NSRange(header.range.location..<(rows.last ?? separator).range.upperBound)
  }

  public static func tables(in source: String) throws -> [Self] {
    try MarkdownParser.parse(source).tables
  }
}

extension MarkdownDocument {
  package var tables: [MarkdownTable] {
    blocks.compactMap {
      if case let .table(table) = $0 { return table }
      return nil
    }
  }
}

extension MarkdownParser {
  /// Group only ordinary lines. A fence (including an unfinished one) already
  /// owns its contents, and a heading cannot accidentally become a cell.
  static func groupingTables(
    _ blocks: [MarkdownDocument.Block], in source: String,
  ) throws -> [MarkdownDocument.Block] {
    var result: [MarkdownDocument.Block] = []
    var i = 0
    while i < blocks.count {
      try Task.checkCancellation()
      guard i + 1 < blocks.count,
        let header = row(blocks[i], in: source),
        let divider = row(blocks[i + 1], in: source),
        divider.cells.count == header.cells.count,
        divider.cells.allSatisfy({ $0.text.wholeMatch(of: /:?-+:?/) != nil })
      else {
        result.append(blocks[i])
        i += 1
        continue
      }
      let alignments = divider.cells.map { cell -> MarkdownTable.Alignment in
        switch (cell.text.first == ":", cell.text.last == ":") {
          case (true, true): .centre
          case (true, false): .leading
          case (false, true): .trailing
          default: .unspecified
        }
      }
      i += 2
      var rows: [MarkdownTable.Row] = []
      while i < blocks.count, let body = row(blocks[i], in: source) {
        try Task.checkCancellation()
        rows.append(body)
        i += 1
      }
      result.append(.table(.init(header: header, separator: divider, rows: rows, alignments: alignments)))
    }
    return result
  }

  private static func row(_ block: MarkdownDocument.Block, in source: String) -> MarkdownTable.Row? {
    guard case let .line(nil, bounds, code) = block,
      let indices = Range(bounds.utf16, in: source)
    else { return nil }
    let line = source[indices]
    guard line.contains("|"), !line.hasPrefix("    "), !line.hasPrefix("\t") else { return nil }
    var pipes: [String.Index] = []
    var escaped = false
    var span = 0
    for index in line.indices {
      if line[index] == "|", !escaped {
        let offset = index.utf16Offset(in: source)
        while span < code.count, code[span].closing.utf16.upperBound <= offset { span += 1 }
        if span == code.count || offset < code[span].opening.utf16.location {
          pipes.append(index)
        }
      }
      escaped = line[index] == "\\" && !escaped
    }
    guard let first = pipes.first, let last = pipes.last else { return nil }
    let afterLast = line.index(after: last)
    let leading = line[..<first].allSatisfy(\.isWhitespace)
    let trailing = line[afterLast...].allSatisfy(\.isWhitespace)
    var start = leading ? line.index(after: first) : line.startIndex
    var cells: [MarkdownTable.Cell] = []
    span = 0
    func appendCell(to end: String.Index) {
      let raw = line[start..<end]
      var text = raw.drop(while: { $0 == " " || $0 == "\t" })
      while text.last == " " || text.last == "\t" { text = text.dropLast() }
      let content = NSRange(text.startIndex..<text.endIndex, in: source)
      let spanStart = span
      while span < code.count, code[span].closing.utf16.upperBound <= content.upperBound { span += 1 }
      cells.append(
        .init(
          range: NSRange(start..<end, in: source), content: content,
          text: text, code: Array(code[spanStart..<span]),))
    }
    for pipe in pipes.dropFirst(leading ? 1 : 0) {
      appendCell(to: pipe)
      start = line.index(after: pipe)
    }
    if !trailing { appendCell(to: line.endIndex) }
    guard !cells.isEmpty else { return nil }
    return .init(
      range: bounds.utf16, cells: cells,
      pipes: pipes.map {
        NSRange(location: $0.utf16Offset(in: source), length: 1)
      },)
  }
}
