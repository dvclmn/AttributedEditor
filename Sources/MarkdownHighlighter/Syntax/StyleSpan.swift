// Created by Dave Coleman on 28/12/2026.

import Foundation

/// A disjoint stretch of text and its active layers, outermost first.
package struct StyleSpan: Sendable {
  package let range: NSRange
  package var layerNames: [String] {
    layers.map { "\($0.syntax.name) · \($0.fragment.name)" }
  }

  let layers: [SyntaxRun]

  static func compose(_ runs: MarkdownRuns) throws -> [Self] {
    var events: [(offset: Int, index: Int)] = []
    for (index, run) in runs.enumerated() {
      events.append((run.range.location, index))
      events.append((run.range.upperBound, index))
    }
    events.sort { $0.offset < $1.offset }

    var result: [Self] = []
    var active: Set<Int> = []
    var start = 0
    for (offset, index) in events {
      try Task.checkCancellation()
      if offset > start && !active.isEmpty {
        // Emission order places the enclosing heading before its inline children.
        result.append(Self(range: NSRange(start..<offset), layers: active.sorted().map { runs[$0] }))
      }
      if offset == runs[index].range.location {
        active.insert(index)
      } else {
        active.remove(index)
      }
      start = offset
    }
    return result
  }
}
