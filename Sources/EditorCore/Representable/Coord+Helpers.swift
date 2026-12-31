//
//  Coord+Helpers.swift
//  MarkdownEditor
//
//  Created by Dave Coleman on 16/11/2025.
//

import AppKit
import CoreTools
import MarkdownHighlighter
import StringTools

extension AttributedEditorView.Coordinator {
  var defaults: NSTextAttributes { self.parent.defaultAttributes }
  var theme: MarkdownTheme { self.parent.theme }
  var themeResolver: ThemeResolver { self.parent.themeResolver }
//  var font: NSFont { self.parent.font }
  var hasLineNumbers: Bool { self.parent.editorOptions.contains(.lineNumbers) }

  private func apply(
    _ spans: [StyleSpan],
    to view: NSTextView
  ) {
    view.applyStyles(spans, resolver: themeResolver, defaults: defaults)

    if hasLineNumbers {
      view.enclosingScrollView?.verticalRulerView?.needsDisplay = true
      view.needsDisplay = true
    }
  }

  func updateTextView(
    fontChanged: Bool,
//    context: AttributedEditorView.Context
  ) {
    revision += 1
    highlighting?.cancel()
    // Spans describe the source, independently of the face and point size.
    if fontChanged,
      let view = textView,
      !view.hasMarkedText(),
      let analysis,
      view.string.utf8.elementsEqual(analysis.source.utf8)
    {
      apply(analysis.spans, to: view)
      return
    }
    analysis = nil
    let syntax = parent.highlighter.supported.syntax
    highlighting = Task { [weak self, revision] in
      do {
        if !fontChanged {
          try await Task.sleep(for: .milliseconds(100))
        }
        try Task.checkCancellation()
        guard let view = self?.textView, !view.hasMarkedText() else { return }
        let source = view.string
        let (spans, tables) = try await MarkdownHighlighter.analysis(source, syntax: syntax)
        try Task.checkCancellation()
        guard let self, self.revision == revision, self.textView === view,
          !view.hasMarkedText(), view.string.utf8.elementsEqual(source.utf8)
        else { return }
        self.tableSnapshot = tables
        self.analysis = (source, spans)
        self.apply(spans, to: view)
      } catch is CancellationError {
        return
      } catch {
        print("Error building styles: \(error)")
      }
    }
  }

  func logTextKitMode(reason: String, verboseLog: Bool = false) {
    guard let textView else { return }
    var debugText = ""
    if textView.textLayoutManager != nil {
      /// Do nothing, only want to be alerted if not TK2
    } else if let lm = textView.layoutManager {
      debugText = ("🔶 TextKit 1 compatibility mode (\(reason))")
      if verboseLog {
        debugText += " — layoutManager: \(lm)"
      }
    } else {
      debugText = ("⚠️ No layout manager detected (\(reason))")
    }
    if !debugText.isEmpty { print(debugText) }
  }

}
