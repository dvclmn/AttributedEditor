// Created by Dave Coleman on 28/12/2026.

import Foundation

/// Top-level fences and ATX headings. Inline code is scoped to one physical line.
package enum MarkdownParser {
  private struct Fence {
    let marker: Substring
    let info: Substring
    let bodyStart: String.Index

    func closes(with line: Substring) -> Bool {
      let run = line.prefix { $0 == marker.first }
      return run.count >= marker.count && line[run.endIndex...].allSatisfy(isSpace)
    }
  }

  private static func isSpace(_ character: Character) -> Bool {
    character == " " || character == "\t"
  }

  package static func parse(_ source: String) throws -> MarkdownDocument {
    var blocks: [MarkdownDocument.Block] = []
    var fence: Fence?
    var start = source.startIndex

    func range(_ slice: Substring) -> SourceRange {
      SourceRange(slice.startIndex..<slice.endIndex, in: source)
    }

    func finish(_ open: Fence, at end: String.Index, closing: Substring?) {
      blocks.append(.fence(
        opening: range(open.marker), info: range(open.info),
        body: SourceRange(open.bodyStart..<end, in: source), closing: closing.map(range)
      ))
    }

    while start < source.endIndex {
      try Task.checkCancellation()
      let line = source[start...].prefix { !$0.isNewline }
      let next = line.endIndex == source.endIndex ? source.endIndex : source.index(after: line.endIndex)
      defer { start = next }

      let trimmed = line.drop(while: { $0 == " " })
      let eligible = line.distance(from: start, to: trimmed.startIndex) <= 3
      if let open = fence {
        if eligible && open.closes(with: trimmed) {
          finish(open, at: start, closing: trimmed.prefix { $0 == open.marker.first })
          fence = nil
        }
        continue
      }

      if eligible, let first = trimmed.first, first == "`" || first == "~" {
        let marker = trimmed.prefix { $0 == first }
        let info = trimmed[marker.endIndex...].drop(while: isSpace)
        if marker.count >= 3 && (first == "~" || !info.contains("`")) {
          fence = Fence(marker: marker, info: info, bodyStart: next)
          continue
        }
      }

      let hashes = trimmed.prefix { $0 == "#" }
      let rest = trimmed[hashes.endIndex...]
      let heading = eligible && (1...6).contains(hashes.count) && (rest.first.map(isSpace) ?? true)
      var content = line
      if heading {
        var end = rest.endIndex
        while end > rest.startIndex && isSpace(rest[rest.index(before: end)]) {
          end = rest.index(before: end)
        }
        var suffix = end
        while suffix > rest.startIndex && rest[rest.index(before: suffix)] == "#" {
          suffix = rest.index(before: suffix)
        }
        if suffix > rest.startIndex && isSpace(rest[rest.index(before: suffix)]) {
          end = suffix
        }
        content = rest[..<end].drop(while: isSpace)
      }
      blocks.append(.line(
        heading: heading ? range(hashes) : nil, content: range(content),
        code: spans(in: content, source: source)
      ))
    }
    if let fence { finish(fence, at: source.endIndex, closing: nil) }
    return MarkdownDocument(source: source, blocks: try groupingTables(blocks, in: source))
  }

  /// Index the next equal-length delimiter once. Unmatched runs cannot donate
  /// a shorter pair, and shorter runs inside a match remain literal.
  private static func spans(in line: Substring, source: String) -> [MarkdownDocument.CodeSpan] {
    guard line.contains("`") else { return [] }
    var runs: [Range<String.Index>] = []
    var next: [Int: Int] = [:]
    var last: [Int: Int] = [:]
    var remainder = line
    while let start = remainder.firstIndex(of: "`") {
      let run = remainder[start...].prefix { $0 == "`" }
      if let previous = last.updateValue(runs.count, forKey: run.count) {
        next[previous] = runs.count
      }
      runs.append(start..<run.endIndex)
      remainder = remainder[run.endIndex...]
    }
    var result: [MarkdownDocument.CodeSpan] = []
    var i = 0
    while i < runs.count {
      guard let j = next[i] else {
        i += 1
        continue
      }
      result.append(.init(
        opening: SourceRange(runs[i], in: source),
        body: SourceRange(runs[i].upperBound..<runs[j].lowerBound, in: source),
        closing: SourceRange(runs[j], in: source)
      ))
      i = j + 1
    }
    return result
  }
}
