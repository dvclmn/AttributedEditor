// Created by Dave Coleman on 1/1/2027.

import SwiftUI

/// Suitable for a status bar. Word counts use whitespace-separated source tokens.
public struct EditorStatistics: View {
  let inspection: EditorInspection
  @State private var counts: String?

  public init(_ inspection: EditorInspection) {
    self.inspection = inspection
  }

  public var body: some View {
    HStack(spacing: 12) {
      if let counts, inspection.snapshot != nil { Text(counts) }
      if let selection = inspection.selections.first {
        Text("UTF-16 \(selection.inspectionLabel)")
        if inspection.selections.count > 1 { Text("\(inspection.selections.count) selections") }
      }
      if !inspection.context.isEmpty { Text(inspection.context) }
    }
    .font(.caption.monospacedDigit())
    .task(id: inspection.snapshot == nil ? nil : inspection.revision) {
      counts = nil
      guard let source = inspection.snapshot?.document.source else { return }
      let result = await Self.measure(source)
      if !Task.isCancelled { counts = result }
    }
  }

  @concurrent
  private static func measure(_ source: String) async -> String? {
    var words = 0
    var characters = 0
    var inWord = false
    for character in source {
      if characters.isMultiple(of: 1024), Task.isCancelled { return nil }
      characters += 1
      if character.isWhitespace { inWord = false }
      else if !inWord {
        inWord = true
        words += 1
      }
    }
    return "\(words) words · \(characters) characters · \(source.utf8.count) UTF-8 bytes · \(source.utf16.count) UTF-16 units"
  }
}
