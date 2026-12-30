//
//  Coord+Helpers.swift
//  MarkdownEditor
//
//  Created by Dave Coleman on 16/11/2025.
//

import AppKit
import CoreTools
import StringTools
import MarkdownHighlighter

extension AttributedEditorView.Coordinator {
  var defaults: NSTextAttributes { self.parent.defaultAttributes }
  var theme: MarkdownTheme { self.parent.theme }
  var themeResolver: ThemeResolver { self.parent.themeResolver }
  var font: NSFont { self.parent.font }
  var hasLineNumbers: Bool { self.parent.editorOptions.contains(.lineNumbers) }

  private func apply(_ spans: [StyleSpan], to view: NSTextView) {
    view.applyStyles(spans, resolver: themeResolver, defaults: defaults)
    if hasLineNumbers {
      view.enclosingScrollView?.verticalRulerView?.needsDisplay = true
      view.needsDisplay = true
    }
  }

  func updateTextView(fontChanged: Bool = false) {
    revision += 1
    highlighting?.cancel()
    // Spans describe the source, independently of the face and point size.
    if fontChanged, let view = textView, !view.hasMarkedText(),
      let analysis, view.string.utf8.elementsEqual(analysis.source.utf8)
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
        let spans = try await MarkdownHighlighter.analyse(source, syntax: syntax)
        try Task.checkCancellation()
        guard let self, self.revision == revision, self.textView === view,
          !view.hasMarkedText(), view.string.utf8.elementsEqual(source.utf8)
        else { return }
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

  //  public func drawBackground(forGlyphRange glyphsToShow: NSRange, at origin: NSPoint) {
  //    print("Draw background")
  //    guard let textView,
  //      let textStorage = textView.textStorage,
  //      let layoutManager = textView.layoutManager,
  //      let textContainer = textView.textContainer
  //    else { return }
  //
  //    //    layoutManager.cha
  //    //    textStorage.
  //    let charRange = layoutManager.characterRange(
  //      forGlyphRange: glyphsToShow,
  //      actualGlyphRange: nil
  //    )
  //
  //    let highlighter = parent.highlighter
  //    //
  //    textStorage.enumerateAttribute(
  //      .codeBackground,
  //      in: charRange
  //    ) { value, range, _ in
  //
  //      print("Enumerating")
  //      guard let hasBackground = value as? Bool else { return }
  //
  //      if !hasBackground {
  //
  //        let rect = layoutManager.boundingRect(forGlyphRange: glyphsToShow, in: textContainer)
  //
  //        //    for range in highlighter {
  //        //    for range in highlighter.blockRanges {
  //        // Convert NSRange -> NSTextRange
  //        //        guard let textRange = self.textRange(for: range) else { continue }
  //
  //        // Calculate Rect using TextKit 2
  //        //        let rect = self.boundingRect(for: textRange)
  //
  //        guard !rect.isEmpty else { return }
  //
  //        let path = highlighter.drawBlockPath(in: rect)
  //        path.fill()
  //        path.stroke()
  //
  //      }
  //      // convert character range → glyph range
  //      //      let glyphRange = layoutManager.glyphRange(
  //      //        forCharacterRange: range,
  //      //        actualCharacterRange: nil
  //      //      )
  //
  //      // enumerate line fragments and draw
  //    }
  //  }

}

//  func updateInsertionPointPosition() {
//    DispatchQueue.main.async {
//      self.parent.cursorPosition = self.textView?.insertionPointPosition()
//
//      /// Update typing attributes so new text matches existing style
//      self.textView?.syncTypingAttributes()
//    }
//  }

//  func applyHighlighting(in textView: any Highlightable) {

//    let highlighter = self.parent.highlighter
//
//    let text = textView.string
//    let affectedRange = textView.documentNSRange
//
//    Task {
//      await self.debouncer.execute { @MainActor in
//
//        let runs = highlighter.buildStyles(in: text)
//
//        //        highlighter.applyStyles(
//        //          runs: runs,
//        //          textView: textView,
//        //          affectedRange: affectedRange,
//        //          font: self.parent.font,
//        //          defaults: defaults
//        //        )
//
//        //        textView.updateHighlighter(with: highlighter)
//
//        /// Refresh line numbers
//        if self.parent.editorOptions.contains(.lineNumbers) {
//          textView.enclosingScrollView?.verticalRulerView?.needsDisplay = true
//          textView.needsDisplay = true
//        }
//      }
//    }
//  }
//}

//extension AttributedEditorView.Coordinator {
//  @MainActor
//  public func applyStyles(
//    runs: [SyntaxRun],
//    //    textView: NSTextView,
//    affectedRange: NSRange,
//    //    font: NSFont,
//    //    defaults: NSTextAttributes
//  ) {
//
//    guard let textView,
//      let tcs = textView.textContentStorage,
//      let ts = tcs.textStorage
//    else { return }
//    //    guard let textStorage = textView.textStorage else { return }
//    //    let text = textStorage.string
//    let text = textView.string
//    let defaults = self.parent.defaultAttributes
//    let font = self.parent.font
//    //    let resolver = ThemeResolver(theme)
//
//    ts.beginEditing()
//
//    //    var attrWithDebug = defaults
//    //    attrWithDebug.updateValue(
//    //      NSFont.monospacedSystemFont(ofSize: 13, weight: .medium), forKey: .font
//    //      NSColor.blue.withAlphaComponent(0.18), forKey: .backgroundColor
//    //    )
//
//    //    print("Font attributes: ", thing.keys)
//
//    ts.setAttributes(defaults, range: affectedRange)
//
//    /// Apply each highlighted range's attributes
//    for run in runs {
//
//      let range = run.nsRange(in: text)?.intersection(affectedRange)
//      guard let range else { continue }
//
//      //      let resolved = resolver.resolveStyleToken(for: run)
//      var attrs = run.attributes
//
//      let traits = attrs[.fontTraits]
//      let adjustedFont = traits?.constructFont(font: font, sizeScale: 0.94)
//
//      attrs[.font] = adjustedFont
//
//      print("Attributes for \(run.syntax.name, default: "No fragment desc").")
//      //      print("Range preview: \(run.range.withPreview(in: text))")
//      print("\(attrs.description)\n")
//
//      ts.setAttributes(attrs.toNSAttributes, range: range)
//
//    }
//
//    textView.syncTypingAttributes()
//
//    ts.endEditing()
//
//  }
//
//  func logTextKitMode(reason: String, verboseLog: Bool = false) {
//    guard let textView else { return }
//    var debugText = ""
//    if textView.textLayoutManager != nil {
//      /// Do nothing, only want to be alerted if not TK2
//      //      debugText = "🟢 TextKit 2 active (\(reason))"
//      //      if verboseLog {
//      //        debugText += " — textLayoutManager: \(tlm)"
//      //      }
//
//    } else if let lm = textView.layoutManager {
//      debugText = ("🔶 TextKit 1 compatibility mode (\(reason))")
//      if verboseLog {
//        debugText += " — layoutManager: \(lm)"
//      }
//    } else {
//      debugText = ("⚠️ No layout manager detected (\(reason))")
//    }
//    print(debugText)
//  }
//
//}
