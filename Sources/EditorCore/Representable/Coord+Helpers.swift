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
    if let highlighting {
      highlighting.cancel()
      record("Cancel requested for r\(revision - 1)")
      self.highlighting = nil
    }
    // Spans describe the source, independently of the face and point size.
    if fontChanged,
      let view = textView,
      !view.hasMarkedText(),
      let analysis,
      view.string.utf8.elementsEqual(analysis.document.source.utf8)
    {
      apply(analysis.spans, to: view)
      transition("Restyled from cache · main")
      return
    }
    analysis = nil
    let syntax = parent.highlighter.supported.syntax
    transition(fontChanged ? "Queued · font" : "Debouncing · 100 ms")
    highlighting = Task(name: "Markdown r\(revision)") { [weak self, revision] in
      defer {
        if self?.revision == revision { self?.highlighting = nil }
      }
      do {
        if !fontChanged {
          try await Task.sleep(for: .milliseconds(100))
        }
        try Task.checkCancellation()
        guard let view = self?.textView else { return }
        guard !view.hasMarkedText() else {
          self?.transition("Skipped · marked text")
          return
        }
        self?.transition("Parse + compose · concurrent")
        let source = view.string
        let result = try await MarkdownHighlighter.snapshot(source, syntax: syntax)
        try Task.checkCancellation()
        guard let self, self.revision == revision, self.textView === view,
          !view.hasMarkedText(), view.string.utf8.elementsEqual(source.utf8)
        else {
          if self?.revision == revision { self?.transition("Discarded · source, view or composition changed") }
          return
        }
        self.tableSnapshot = result.tables
        self.analysis = result
        self.apply(result.spans, to: view)
        self.transition(view.textContentStorage?.textStorage == nil ? "No TextKit 2 storage" : "Applied · main")
      } catch is CancellationError {
        return
      } catch {
        if self?.revision == revision { self?.transition("Analysis failed") }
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
