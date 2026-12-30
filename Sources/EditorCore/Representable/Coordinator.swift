//
//  Coordinator.swift
//  MarkdownEditor
//
//  Created by Dave Coleman on 14/8/2024.
//

import MarkdownHighlighter
import SwiftUI

extension AttributedEditorView {

  @MainActor
  public class Coordinator: NSObject,
    NSTextViewDelegate,
    @MainActor NSTextContentStorageDelegate
  {
    var parent: AttributedEditorView
    var appliedFont: NSFont?
    weak var textView: NSTextView?

    public init(_ view: AttributedEditorView) {
      self.parent = view
    }

    var analysis: (source: String, spans: [StyleSpan])?
    var revision: UInt64 = 0
    var highlighting: Task<Void, Never>?
  }
}

extension AttributedEditorView.Coordinator {

  // MARK: - Text Changed
  /// This is for communicating changes from within AppKit, back to SwiftUI
  public func textDidChange(_ notification: Notification) {
    guard let textView else { return }

    /// Update the binding immediately so SwiftUI stays in sync
    parent.text = textView.string
    self.updateTextView()

    logTextKitMode(reason: "textDidChange")

  }

  // MARK: - Selection Changed
  public func textViewDidChangeSelection(_ notification: Notification) {
  }
}
