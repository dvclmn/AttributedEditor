// Created by Dave Coleman on 1/1/2027.

import MarkdownHighlighter
import MarkdownParsing
import SwiftUI

extension EnvironmentValues {
  @Entry var editorInspection: EditorInspection? = nil
}

/// One per editor. Only inspector subviews observe the changing values.
@MainActor @Observable
public final class EditorInspection {
  public init() {}

  struct Line: Equatable {
    let range: NSRange
    let midY: CGFloat
  }

  var lines: [Line] = []
  var revision: UInt64 = 0
  var phase = "Idle"
  var events: [String] = []
  var snapshot: MarkdownHighlighter.Snapshot?
  var selections: [NSRange] = []
  var context = ""
  var settings = ""
  var marked = false
  var tableCount: Int?
  var usingTextKit2 = true

  // Commands can arrive during an AppKit update. Publish after it returns.
  @ObservationIgnored var pending: [String] = []
}

extension AttributedEditorView.Coordinator {
  func transition(_ description: String) {
    phase = description
    record(description)
  }

  func record(_ event: @autoclosure () -> String) {
    guard let inspection = parent.inspection else { return }
    inspection.pending.append("r\(revision)  \(event())")
    refreshInspection()
  }

  func refreshInspection(scrollOnly: Bool = false) {
    guard parent.inspection != nil else { return }
    if !scrollOnly { needsInspectionDetails = true }
    guard !refreshQueued else { return }
    refreshQueued = true
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      refreshQueued = false
      guard let panel = parent.inspection, let view = textView else { return }
      panel.lines = Self.visibleLines(in: view)
      guard needsInspectionDetails else { return }
      needsInspectionDetails = false
      if !panel.pending.isEmpty {
        panel.events = Array((panel.events + panel.pending).suffix(40))
        panel.pending.removeAll(keepingCapacity: true)
      }
      let marked = view.hasMarkedText()
      if panel.revision != revision || panel.phase != phase || panel.marked != marked {
        panel.snapshot = marked ? nil : analysis
        panel.revision = revision
        panel.phase = phase
        panel.marked = marked
      }
      panel.selections = view.selectedRanges.map(\.rangeValue)
      panel.tableCount = tableSnapshot?.count
      panel.context = marked ? "Composing" : tableContext(view)
      panel.usingTextKit2 = view.textLayoutManager != nil
      let font = parent.font
      let width = Int(view.textContainer?.size.width ?? 0)
      let padding = Int(view.textContainer?.lineFragmentPadding ?? 0)
      let syntax = parent.highlighter.supported.syntax.map(\.name).joined(separator: ", ")
      panel.settings = """
        \(font.fontName) · \(font.pointSize) pt
        Mono · \(parent.monospacedFont?.fontName ?? "default")
        Container \(width) pt · padding \(padding) pt
        Insets \(Int(view.textContainerInset.width)) × \(Int(view.textContainerInset.height)) pt
        Tables \(parent.tableEditing ? "on" : "off") · ruler \(hasLineNumbers ? "on" : "off")
        \(syntax)
        """
    }
  }

  private func tableContext(_ view: NSTextView) -> String {
    let selection = view.selectedRange()
    guard let table = tableSnapshot?.first(where: {
      $0.range.location <= selection.location && selection.upperBound <= $0.range.upperBound
    }) else { return "" }
    guard let position = table.position(containing: selection) else { return "Table · separator or selection" }
    let row = position.row == 0 ? "Header" : "Row \(position.row)"
    let cell = "\(row) · column \(position.column + 1)"
    guard parent.tableEditing, view.isEditable, view.selectedRanges.count == 1 else { return cell }
    if table.moving(position, .next) == nil { return cell + " · Tab appends a row" }
    if let editedLocation,
      table.position(containing: NSRange(location: editedLocation, length: 0)) == position {
      return cell + " · Tab checks alignment"
    }
    return cell + (navigatedCell == selection ? " · navigating" : " · editing")
  }

  /// Read laid-out fragments only. Never ask for the legacy layout manager.
  private static func visibleLines(in view: NSTextView) -> [EditorInspection.Line] {
    guard let layout = view.textLayoutManager, let storage = layout.textContentManager,
      let viewport = layout.textViewportLayoutController.viewportRange,
      let scroll = view.enclosingScrollView else { return [] }
    let visible = view.visibleRect
    let origin = view.textContainerOrigin.y
    var lines: [EditorInspection.Line] = []
    layout.enumerateTextLayoutFragments(from: viewport.location, options: []) { fragment in
      let top = fragment.layoutFragmentFrame.minY + origin
      guard top < visible.maxY else { return false }
      guard let element = fragment.textElement?.elementRange else { return true }
      let start = storage.offset(from: storage.documentRange.location, to: element.location)
      for line in fragment.textLineFragments {
        let bounds = line.typographicBounds.offsetBy(dx: 0, dy: top)
        guard bounds.maxY > visible.minY, bounds.minY < visible.maxY else { continue }
        let point = view.convert(NSPoint(x: 0, y: bounds.midY), to: scroll)
        let y = scroll.isFlipped ? point.y - scroll.bounds.minY : scroll.bounds.maxY - point.y
        let range = NSRange(location: start + line.characterRange.location, length: line.characterRange.length)
        lines.append(.init(range: range, midY: y))
      }
      return true
    }
    return lines
  }
}

extension NSRange {
  var inspectionLabel: String { "\(location)..<\(upperBound)" }
}

extension Array where Element == StyleSpan {
  /// Composed spans are sorted and disjoint. Seek directly to the visible slice.
  func overlapping(_ range: NSRange) -> ArraySlice<StyleSpan> {
    guard range.length > 0 else { return self[0..<0] }
    var low = 0
    var high = count
    while low < high {
      let mid = low + (high - low) / 2
      if self[mid].range.upperBound <= range.location { low = mid + 1 }
      else { high = mid }
    }
    return self[low...].prefix { $0.range.location < range.upperBound }
  }
}
