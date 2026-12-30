//
//  Representible.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 15/11/2025.
//

import AppKit
import CoreTools
import MarkdownHighlighter
import SwiftUI

public struct AttributedEditorView: NSViewRepresentable {
  @Environment(\.editorMaxTextWidth) private var maxTextWidth
  @Environment(\.insets) private var insets
  @Environment(\.editorBaseFont) var editorBaseFont
  @Environment(\.editorMonospacedFont) var monospacedFont
  @Environment(\.editorTableEditing) var tableEditing
  @Environment(\.font) var swiftUIFont
  @Environment(\.fontResolutionContext) var fontResolutionContext
  @Environment(\.editorOptions) var editorOptions
  @Environment(\.lineSpacing) var lineSpacing

  @Binding var text: String

  var highlighter: MarkdownHighlighter
  var theme: MarkdownTheme
  
  public init(
    text: Binding<String>,
    theme: MarkdownTheme = .default
  ) {
    self._text = text
    self.highlighter = MarkdownHighlighter()
    self.theme = theme
  }
}

extension AttributedEditorView {

  public func makeNSView(context: Context) -> NSScrollView {
    /// Create the scroll view container
    let scrollView = EditorScrollView()
    setUpScrollView(scrollView)

    let textView = NSTextView(usingTextLayoutManager: true)
    textView.frame = scrollView.contentView.bounds
    textView.autoresizingMask = [.width]
    textView.textContentStorage?.delegate = context.coordinator
    textView.delegate = context.coordinator
    context.coordinator.textView = textView
    textView.setUpTextView()
    configureTextDefaults(
      textView,
      scrollWidth: scrollView.contentSize.width,
      context: context
    )
    context.coordinator.logTextKitMode(reason: "makeNSView")
    scrollView.documentView = textView
    scrollView.configureColumn(maxTextWidth: maxTextWidth, insets: insets)
    handleLineNumbersIfNeeded(for: scrollView, textView: textView)

    return scrollView
  }

  // MARK: - SwiftUI Updated
  /// This is for communicating changes from SwiftUI back to AppKit

  public func updateNSView(_ scrollView: NSScrollView, context: Context) {
    guard let textView = scrollView.documentView as? NSTextView else { return }

    (scrollView as? EditorScrollView)?.configureColumn(maxTextWidth: maxTextWidth, insets: insets)

    let coordinator = context.coordinator
    let fontChanged = coordinator.appliedFont != font || coordinator.parent.monospacedFont != monospacedFont
    coordinator.appliedFont = font
    coordinator.parent = self

    let sourceChanged = !textView.string.utf8.elementsEqual(text.utf8)
    if !tableEditing || sourceChanged {
      coordinator.navigatedCell = nil
      coordinator.editedLocation = nil
      coordinator.tableSnapshot = nil
    }
    if sourceChanged {
      // Undo or external replacement can shorten the note past the old selection.
      let selection = textView.selectedRange()
      textView.string = text
      let length = text.utf16.count
      let start = min(selection.location, length)
      textView.setSelectedRange(
        NSRange(location: start, length: min(selection.length, length - start))
      )
    }
    if fontChanged {
      // Setting NSTextView.font here would flatten headings until highlighting finishes.
      textView.typingAttributes = defaultAttributes
    }
    if sourceChanged || fontChanged {
      coordinator.updateTextView(fontChanged: fontChanged)
    }
  }

  public func makeCoordinator() -> Coordinator {
    Coordinator(self)
  }
}

private final class EditorScrollView: NSScrollView {
  private var maxTextWidth: CGFloat?
  private var insets: CGSize?

  func configureColumn(maxTextWidth: CGFloat?, insets: CGSize) {
    guard self.maxTextWidth != maxTextWidth || self.insets != insets else { return }
    self.maxTextWidth = maxTextWidth
    self.insets = insets
    updateColumn()
  }

  override func layout() {
    super.layout()
    updateColumn()
  }

  private func updateColumn() {
    guard let insets, let textView = documentView as? NSTextView,
          let container = textView.textContainer else { return }

    // Keep the minimum margins as line padding. Only the surplus width
    // becomes a text container inset, leaving the document full width.
    if container.lineFragmentPadding != insets.width {
      container.lineFragmentPadding = insets.width
    }
    let available = contentView.bounds.width - 2 * insets.width
    let extra = maxTextWidth.map { max(0, available - $0) } ?? 0
    let inset = CGSize(width: extra / 2, height: insets.height)
    if textView.textContainerInset != inset {
      textView.textContainerInset = inset
    }
  }
}
