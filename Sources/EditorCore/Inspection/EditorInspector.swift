// Created by Dave Coleman on 1/1/2027.

import MarkdownHighlighter
import MarkdownParsing
import SwiftUI

extension View {
  /// Keep the modifier installed and pass nil to close without replacing the editor.
  public func editorInspector(_ inspection: EditorInspection?) -> some View {
    modifier(InspectorLayout(panel: inspection))
  }
}

private enum Mode: String, CaseIterable {
  case lines = "Lines"
  case tree = "Tree"
  case trace = "Trace"
}

private enum Detail: String, CaseIterable {
  case ranges = "UTF-16 ranges"
  case layers = "Style layers"
  case settings = "Settings"
  case events = "Events"
}

private struct InspectorLayout: ViewModifier {
  let panel: EditorInspection?
  @State private var mode = Mode.lines
  @State private var details = Set(Detail.allCases)

  func body(content: Content) -> some View {
    VStack(spacing: 0) {
      if let panel {
        HStack {
          PipelineStatus(panel: panel)
          Spacer()
          Picker("Inspector", selection: $mode) {
            ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
          }
          .labelsHidden()
          .pickerStyle(.segmented)
          .fixedSize()
          Menu {
            ForEach(Detail.allCases, id: \.self) { detail in
              Toggle(
                detail.rawValue,
                isOn: Binding(
                  get: { details.contains(detail) },
                  set: { if $0 { details.insert(detail) } else { details.remove(detail) } },
                ),)
            }
          } label: {
            Label("Show details", systemImage: "slider.horizontal.3")
          }
          .menuStyle(.borderlessButton)
          .fixedSize()
        }
        .padding(8)
        Divider()
      }
      HStack(spacing: 0) {
        content.environment(\.editorInspection, panel)
        if let panel {
          Divider()
          Group {
            switch mode {
              case .lines: LineInspector(panel: panel, details: details)
              case .tree: BlockInspector(panel: panel, details: details)
              case .trace: TraceInspector(panel: panel, details: details)
            }
          }
          .font(.system(.caption, design: .monospaced))
          .frame(minWidth: 250, idealWidth: 330, maxWidth: 390, maxHeight: .infinity)
          .background(.quaternary.opacity(0.35))
        }
      }
    }
  }
}

private struct PipelineStatus: View {
  let panel: EditorInspection

  var body: some View {
    HStack {
      Circle().fill(panel.snapshot == nil ? Color.orange : Color.green).frame(width: 7, height: 7)
      Text("r\(panel.revision)").monospacedDigit().bold()
      Text(panel.marked ? "Marked text" : panel.phase).foregroundStyle(.secondary)
    }
    .lineLimit(1)
    .font(.callout)
  }
}

private struct LineInspector: View {
  let panel: EditorInspection
  let details: Set<Detail>

  var body: some View {
    GeometryReader { proxy in
      if !panel.usingTextKit2 {
        Text("Line positions need TextKit 2. Try turning off the line-number ruler.")
          .padding()
      } else {
        ForEach(panel.lines.indices, id: \.self) { index in
          let line = panel.lines[index]
          let active = panel.selections.contains { selection in
            selection.length == 0
              ? NSLocationInRange(selection.location, line.range) || selection == line.range
              : NSIntersectionRange(selection, line.range).length > 0
          }
          let spans = panel.snapshot?.spans.overlapping(line.range) ?? []
          let labels = spans.prefix(12).map { span in
            let prefix = details.contains(.ranges) ? span.range.inspectionLabel + " " : ""
            return prefix + span.layerNames.joined(separator: " + ")
          }.joined(separator: "   /   ")
          HStack(spacing: 8) {
            if details.contains(.ranges) {
              Text(line.range.inspectionLabel).foregroundStyle(.secondary)
            }
            if details.contains(.layers) {
              Text(panel.snapshot == nil ? "…" : (labels.isEmpty ? "Plain" : labels))
            } else if !details.contains(.ranges) {
              Text("\(spans.count) spans")
            }
            Spacer(minLength: 0)
          }
          .lineLimit(1)
          .padding(.horizontal, 8)
          .frame(width: proxy.size.width)
          .background(active ? Color.accentColor.opacity(0.16) : .clear)
          .help(labels + (spans.count > 12 ? " …" : ""))
          .position(x: proxy.size.width / 2, y: line.midY)
        }
      }
    }
    .clipped()
  }
}

private struct TraceInspector: View {
  let panel: EditorInspection
  let details: Set<Detail>

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 10) {
        Text("Selection · UTF-16").bold()
        Text(panel.selections.map(\.inspectionLabel).joined(separator: ", "))
        if !panel.context.isEmpty { Text(panel.context).foregroundStyle(.tint) }
        Text("Table cache · " + (panel.tableCount.map { String($0) } ?? "empty"))
        if let snapshot = panel.snapshot {
          Text("\(snapshot.document.blocks.count) blocks · \(snapshot.spans.count) spans")
          if let selection = panel.selections.first {
            let probe = NSRange(location: selection.location, length: max(1, selection.length))
            let spans = snapshot.spans.overlapping(probe)
            Text("At selection · \(spans.count) spans").bold()
            ForEach(spans.prefix(30).indices, id: \.self) { i in
              Text(spans[i].range.inspectionLabel + "  " + spans[i].layerNames.joined(separator: " + "))
            }
            if spans.count > 30 { Text("Showing first 30") }
          }
        }
        if details.contains(.settings) {
          Divider()
          Text(panel.usingTextKit2 ? "TextKit 2" : "Legacy layout").bold()
          Text(panel.settings)
        }
        if details.contains(.events) {
          Divider()
          Text("Events · newest first").bold()
          ForEach(panel.events.indices.reversed(), id: \.self) { i in
            Text(panel.events[i])
          }
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding()
      .textSelection(.enabled)
    }
  }
}

private struct BlockInspector: View {
  let panel: EditorInspection
  let details: Set<Detail>

  var body: some View {
    if let document = panel.snapshot?.document {
      ScrollView {
        LazyVStack(alignment: .leading, spacing: 10) {
          Text("Document · \(document.blocks.count) blocks").bold()
          ForEach(document.blocks.indices, id: \.self) { i in
            block(document.blocks[i], source: document.source)
          }
        }
        .padding()
      }
    } else {
      Text(panel.marked ? "Composing text" : panel.phase).foregroundStyle(.secondary)
    }
  }

  private func label(_ name: String, _ range: NSRange) -> some View {
    HStack {
      Text(name).lineLimit(1)
      Spacer(minLength: 4)
      if details.contains(.ranges) {
        Text(range.inspectionLabel).foregroundStyle(.secondary)
      }
    }
  }

  private func excerpt(_ range: SourceRange, in source: String) -> String {
    guard let bounds = Range(range.utf16, in: source) else { return "" }
    return String(source[bounds].prefix(32))
  }

  @ViewBuilder
  private func block(_ block: MarkdownDocument.Block, source: String) -> some View {
    switch block {
      case let .line(heading, content, code):
        let kind = heading.map { "H\($0.utf16.length)" } ?? (content.utf16.length == 0 ? "Blank" : "Line")
        let title = kind + "  " + excerpt(content, in: source)
        if heading == nil && code.isEmpty {
          label(title, content.utf16)
        } else {
          DisclosureGroup {
            if let heading { label("Heading marker", heading.utf16) }
            label("Content", content.utf16)
            ForEach(code.indices, id: \.self) { i in
              label("Inline code", code[i].body.utf16)
            }
          } label: {
            Text(title).lineLimit(1)
          }
        }
      case let .fence(opening, info, body, closing):
        DisclosureGroup {
          label("Opening", opening.utf16)
          label("Info", info.utf16)
          label("Body", body.utf16)
          if let closing { label("Closing", closing.utf16) }
        } label: {
          Text("Fence · " + excerpt(info, in: source) + (closing == nil ? " · unclosed" : ""))
        }
      case .table(let table):
        DisclosureGroup {
          row("Header", table.header)
          label("Separator", table.separator.range)
          Text(table.alignments.map { String(describing: $0) }.joined(separator: " · "))
            .foregroundStyle(.secondary)
          ForEach(table.rows.indices, id: \.self) { i in
            row("Row \(i + 1)", table.rows[i])
          }
        } label: {
          label("Table · \(table.rows.count) body rows", table.range)
        }
    }
  }

  private func row(_ title: String, _ row: MarkdownTable.Row) -> some View {
    DisclosureGroup {
      ForEach(row.cells.indices, id: \.self) { i in
        let cell = row.cells[i]
        label("C\(i + 1)  " + String(cell.text.prefix(24)), cell.content)
      }
    } label: {
      label("\(title) · \(row.pipes.count) pipes", row.range)
    }
  }
}
