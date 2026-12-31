//
//  Editor+Helpers.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 24/12/2025.
//

@_spi(Internal) import CoreTools
import MarkdownHighlighter
@_spi(Internal) import StringTools
import SwiftUI

extension AttributedEditorView {

  var themeResolver: ThemeResolver {
    .init(
      theme: theme,
      supported: highlighter.supported,
      monospacedFont: monospacedFont,
    )
  }

  func configureTextDefaults(
    _ textView: NSTextView,
    scrollWidth: CGFloat,
    context: Context,
  ) {
    let env = context.environment
//    let font = NSFont.systemFont(ofSize: 14)
//    let font = font(context: context)

    textView.isEditable = env.isEditable
    context.coordinator.appliedFont = font
    textView.font = font
    textView.typingAttributes = defaultAttributes
    textView.defaultParagraphStyle = defaultParagraphStyle
//    textView.defaultParagraphStyle = defaultParagraphStyle(context: context)
    textView.textContainer?.containerSize = NSSize(
      width: scrollWidth,
      height: CGFloat.greatestFiniteMagnitude,
    )
  }

  package func setUpScrollView(
    _ scrollView: NSScrollView
  ) {
    scrollView.hasVerticalScroller = true
    scrollView.hasHorizontalScroller = false
    scrollView.autohidesScrollers = true
    scrollView.borderType = .noBorder
    scrollView.drawsBackground = false
  }

  var defaultParagraphStyle: NSMutableParagraphStyle {
    let paraStyle = NSMutableParagraphStyle()

    paraStyle.lineSpacing = lineSpacing
    return paraStyle
  }
//  func defaultParagraphStyle(context: Context) -> NSMutableParagraphStyle {
//    let style = NSMutableParagraphStyle()
//
//    style.lineSpacing = context.environment.lineSpacing
//    return style
//  }

  package var defaultAttributes: NSTextAttributes {
    return [
      .font: font,
      .foregroundColor: theme.textColour,
      .paragraphStyle: defaultParagraphStyle,
    ]
  }

//  package func handleLineNumbers(
//    for scrollView: NSScrollView,
//    textView: NSTextView,
//  ) {
//
//    let rulerView = LineNumberRulerView(textView: textView)
//    scrollView.verticalRulerView = rulerView
//    scrollView.hasVerticalRuler = true
//    scrollView.rulersVisible = true
//
//    observeScroll(for: scrollView)
//  }

  package func handleLineNumbersIfNeeded(
    for scrollView: NSScrollView,
    textView: NSTextView,
//    coordinator: Coordinator
  ) {
//    if coordinator.hasLineNumbers {
          if editorOptions.contains(.lineNumbers) {
      let rulerView = LineNumberRulerView(textView: textView)
      scrollView.verticalRulerView = rulerView
      scrollView.hasVerticalRuler = true
      scrollView.rulersVisible = true
    }
    observeScroll(for: scrollView)
  }

  package func observeScroll(for scrollView: NSScrollView) {
    /// Post a notification when text view is scrolled so line numbers update
    NotificationCenter.default.addObserver(
      forName: NSView.boundsDidChangeNotification,
      object: scrollView.contentView,
      queue: .main,
    ) { _ in
      Task { @MainActor in
        scrollView.verticalRulerView?.needsDisplay = true
      }
    }
  }
  var font: NSFont {
    if let editorBaseFont { return editorBaseFont }
    guard #available(macOS 26, iOS 26, *), let swiftUIFont else {
      return NSFont.systemFont(ofSize: 14)
    }
    let resolved = swiftUIFont.resolveCompatible(in: fontResolutionContext)
    return resolved.toNSFont
  }
//  func font(context: Context) -> NSFont {
//    if let editorBaseFont { return editorBaseFont }
//    guard #available(macOS 26, iOS 26, *), let swiftUIFont else {
//      return NSFont.systemFont(ofSize: 14)
//    }
//    let resolved = swiftUIFont.resolveCompatible(in: context.environment.fontResolutionContext)
//    return resolved.toNSFont
//  }
}
