// Created by Dave Coleman on 30/12/2026.

import Foundation

extension MarkdownTable {
  /// Row zero is the header. The separator is never a navigation destination.
  package struct Position: Equatable, Sendable {
    package let row: Int
    package let column: Int

    package init(row: Int, column: Int) {
      self.row = row
      self.column = column
    }
  }

  package enum Movement {
    case next, previous, left, right, up, down
  }

  package func cell(at position: Position) -> Cell? {
    guard (0...rows.count).contains(position.row) else { return nil }
    let row = position.row == 0 ? header : rows[position.row - 1]
    guard row.cells.indices.contains(position.column) else { return nil }
    return row.cells[position.column]
  }

  package func position(containing selection: NSRange) -> Position? {
    for (index, row) in ([header] + rows).enumerated() {
      guard row.range.location <= selection.location, selection.upperBound <= row.range.upperBound
      else { continue }
      for (column, cell) in row.cells.enumerated()
      where cell.range.location <= selection.location && selection.upperBound <= cell.range.upperBound {
        return Position(row: index, column: column)
      }
      // A caret just outside an outer pipe still belongs to the nearest cell.
      if selection.length == 0 {
        return Position(row: index, column: selection.location == row.range.upperBound ? row.cells.count - 1 : 0)
      }
    }
    return nil
  }

  package func moving(_ position: Position, _ movement: Movement) -> Position? {
    var row = position.row
    var column = position.column
    switch movement {
      case .left: column -= 1
      case .right: column += 1
      case .up: row -= 1
      case .down: row += 1
      case .next:
        column += 1
        if cell(at: .init(row: row, column: column)) == nil {
          row += 1
          column = 0
        }
      case .previous:
        column -= 1
        if column < 0 && row > 0 {
          row -= 1
          column = (row == 0 ? header : rows[row - 1]).cells.count - 1
        }
    }
    let target = Position(row: row, column: column)
    return cell(at: target) == nil ? nil : target
  }

  package struct Edit: Sendable {
    package let range: NSRange
    package let replacement: String
  }

  /// Canonical pipe-framed rows. Keep original line endings, indentation of
  /// framed headers and all cell contents. Never guess missing or excess cells.
  /// Width is a basic grapheme count, not a measure of fallback glyph advances.
  package func alignmentEdits(in source: String, appendingRow: Bool = false) -> [Edit]? {
    let count = header.cells.count
    guard rows.allSatisfy({ $0.cells.count == count }),
      let firstPipe = header.pipes.first, let firstCell = header.cells.first,
      let prefix = Range(NSRange(header.range.location..<firstPipe.location), in: source)
    else { return nil }
    let indent = firstPipe.location < firstCell.range.location ? String(source[prefix]) : ""
    var widths = alignments.map { $0 == .centre ? 5 : $0 == .unspecified ? 3 : 4 }
    for row in [header] + rows {
      for (i, cell) in row.cells.enumerated() {
        widths[i] = max(widths[i], cell.text.count + 2)
      }
    }
    // A single huge pasted value must not expand every row without bound.
    let lineWidth = widths.reduce(indent.count + count + 1, +)
    guard lineWidth <= 4_000_000 / (rows.count + (appendingRow ? 3 : 2)) else { return nil }

    func render(_ row: Row?, divider: Bool = false) -> String {
      var line = indent + "|"
      for i in widths.indices {
        let alignment = alignments[i]
        if divider {
          let left = alignment == .leading || alignment == .centre ? ":" : ""
          let right = alignment == .trailing || alignment == .centre ? ":" : ""
          line += left + String(repeating: "-", count: widths[i] - left.count - right.count) + right
        } else {
          let text = row.map { String($0.cells[i].text) } ?? ""
          let padding = widths[i] - text.count
          let left = alignment == .trailing ? padding - 1 : alignment == .centre ? padding / 2 : 1
          line += String(repeating: " ", count: left) + text + String(repeating: " ", count: padding - left)
        }
        line += "|"
      }
      return line
    }
    var edits: [Edit] = []
    for row in [header, separator] + rows {
      guard let bounds = Range(row.range, in: source) else { return nil }
      let line = render(row, divider: row.range == separator.range)
      if !source[bounds].utf8.elementsEqual(line.utf8) {
        edits.append(Edit(range: row.range, replacement: line))
      }
    }
    if appendingRow {
      let gap = NSRange(header.range.upperBound..<separator.range.location)
      guard let newline = Range(gap, in: source) else { return nil }
      edits.append(Edit(range: NSRange(location: range.upperBound, length: 0),
                        replacement: String(source[newline]) + render(nil)))
    }
    return edits
  }
}
