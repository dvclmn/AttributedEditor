// Created by Dave Coleman on 30/12/2026.

import AppKit
import MarkdownParsing

extension Editor {
  /// Align the table at the insertion point in the active AttributedEditor.
  @MainActor public static func alignTable() {
    guard let view = NSApp.keyWindow?.firstResponder as? NSTextView,
      let coordinator = view.delegate as? AttributedEditorView.Coordinator
    else { return }
    coordinator.alignTable(in: view)
  }
}

extension AttributedEditorView.Coordinator {
  private func table(in view: NSTextView, selection: NSRange) -> MarkdownTable? {
    guard parent.tableEditing, view.isEditable, !view.hasMarkedText(),
      view.selectedRanges.count == 1, selection.location != NSNotFound else { return nil }
    if tableSnapshot == nil {
      record("Table cache miss · parse on main")
      tableSnapshot = try? MarkdownTable.tables(in: view.string)
    }
    return tableSnapshot?.first {
      $0.range.location <= selection.location && selection.upperBound <= $0.range.upperBound
    }
  }

  fileprivate func alignTable(in view: NSTextView) {
    let selection = view.selectedRange()
    guard let table = table(in: view, selection: selection) else { return }
    let position = table.position(containing: selection)
    let cell = position.flatMap { table.cell(at: $0) }
    let offset = selection.location - (cell?.content.location ?? selection.location)
    let navigating = navigatedCell == selection
    guard let aligned = applyAlignment(table, in: view, append: false) else { return }
    if let position, let target = aligned.cell(at: position) {
      if navigating {
        navigate(to: target, in: view)
      } else {
        let start = min(max(0, offset), target.content.length)
        view.setSelectedRange(NSRange(location: target.content.location + start,
                                      length: min(selection.length, target.content.length - start)))
      }
    } else {
      view.setSelectedRange(selection.length == 0
        ? NSRange(location: aligned.separator.range.location, length: 0) : aligned.range)
    }
  }

  /// Native selection is the navigation highlight. AppKit handles insertion,
  /// paste, dead keys and composition, including replacing selected content.
  private func navigate(to cell: MarkdownTable.Cell, in view: NSTextView) {
    let range = cell.content.length == 0
      ? NSRange(location: cell.range.location + min(1, cell.range.length), length: 0)
      : cell.content
    view.setSelectedRange(range)
    navigatedCell = range
    view.scrollRangeToVisible(range)
  }

  public func textView(
    _ view: NSTextView,
    doCommandBy command: Selector
  ) -> Bool {
    record(NSStringFromSelector(command))
    guard parent.tableEditing, !view.hasMarkedText() else { return false }
    let selection = view.selectedRange()
    let navigating = navigatedCell == selection
    let movement: MarkdownTable.Movement
    let tab = command == #selector(NSResponder.insertTab(_:))
    let backtab = command == #selector(NSResponder.insertBacktab(_:))
    if tab || backtab {
      movement = tab ? .next : .previous
    } else if command == #selector(NSResponder.cancelOperation(_:)) {
      guard let table = table(in: view, selection: selection),
        let position = table.position(containing: selection), let cell = table.cell(at: position)
      else { return false }
      if navigating {
        navigatedCell = nil
        view.setSelectedRange(NSRange(location: table.range.upperBound, length: 0))
      } else {
        navigate(to: cell, in: view)
      }
      return true
    } else {
      guard navigating else { return false }
      switch command {
        case #selector(NSResponder.moveLeft(_:)): movement = .left
        case #selector(NSResponder.moveRight(_:)): movement = .right
        case #selector(NSResponder.moveUp(_:)): movement = .up
        case #selector(NSResponder.moveDown(_:)): movement = .down
        case #selector(NSResponder.insertNewline(_:)):
          navigatedCell = nil
          view.setSelectedRange(NSRange(location: selection.upperBound, length: 0))
          return true
        case #selector(NSResponder.deleteBackward(_:)), #selector(NSResponder.deleteForward(_:)):
          return selection.length == 0
        default: return false
      }
    }
    guard var current = table(in: view, selection: selection),
      let position = current.position(containing: selection) else { return false }
    var target = current.moving(position, movement)
    let append = tab && target == nil
    if backtab && target == nil {
      navigatedCell = nil
      view.setSelectedRange(NSRange(location: current.range.location, length: 0))
      return true
    }
    let edited = editedLocation.map {
      current.position(containing: NSRange(location: $0, length: 0)) == position
    } ?? false
    if append || ((tab || backtab) && edited) {
      if let aligned = applyAlignment(current, in: view, append: append) {
        current = aligned
        target = current.moving(position, movement)
      }
    }
    if let target, let cell = current.cell(at: target) { navigate(to: cell, in: view) }
    return true
  }

  /// Apply the row edits as one native replacement, keeping typing and
  /// formatting separate in the undo stack. Reparse before reusing offsets.
  private func applyAlignment(
    _ table: MarkdownTable, in view: NSTextView, append: Bool
  ) -> MarkdownTable? {
    let source = view.string
    guard let edits = table.alignmentEdits(in: source, appendingRow: append),
      let bounds = Range(table.range, in: source) else { return nil }
    editedLocation = nil
    record(append ? "Append row · \(edits.count) edits" : "Align · \(edits.count) edits")
    guard !edits.isEmpty else { return table }
    let replacement = NSMutableString(string: String(source[bounds]))
    for edit in edits.reversed() {
      let range = NSRange(location: edit.range.location - table.range.location, length: edit.range.length)
      replacement.replaceCharacters(in: range, with: edit.replacement)
    }
    view.breakUndoCoalescing()
    view.insertText(replacement as String, replacementRange: table.range)
    view.breakUndoCoalescing()
    editedLocation = nil
    tableSnapshot = nil
    return self.table(in: view, selection: NSRange(location: table.range.location, length: 0))
  }
}
