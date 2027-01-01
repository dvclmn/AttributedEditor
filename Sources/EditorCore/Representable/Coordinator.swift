//
//  Coordinator.swift
//  MarkdownEditor
//
//  Created by Dave Coleman on 14/8/2024.
//

import MarkdownHighlighter
import MarkdownParsing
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

    public init(
      _ view: AttributedEditorView
    ) {
      self.parent = view
    }

    var analysis: MarkdownHighlighter.Snapshot?
    var phase = "Idle"
    var refreshQueued = false
    var needsInspectionDetails = false
    var tableSnapshot: [MarkdownTable]?
    var navigatedCell: NSRange?
    var editedLocation: Int?
    var revision: UInt64 = 0
    var highlighting: Task<Void, Never>?
  }
}

extension AttributedEditorView.Coordinator {

  // MARK: - Text Changed
  /// This is for communicating changes from within AppKit, back to SwiftUI
  public func textDidChange(_ notification: Notification) {
    guard let textView else { return }

    self.tableSnapshot = nil
    self.navigatedCell = nil
    let undo = textView.undoManager
    self.editedLocation =
      undo?.isUndoing == true || undo?.isRedoing == true
      ? nil : textView.selectedRange().location
    /// Update the binding immediately so SwiftUI stays in sync
    self.parent.text = textView.string
    self.updateTextView(fontChanged: false)

    self.logTextKitMode(reason: "textDidChange")

  }

  // MARK: - Selection Changed
  public func textViewDidChangeSelection(_ notification: Notification) {
    refreshInspection()
    if textView?.selectedRange() != navigatedCell { navigatedCell = nil }
  }
}
