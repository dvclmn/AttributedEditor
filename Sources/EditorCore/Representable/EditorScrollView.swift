//
//  EditorScrollView.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 31/12/2026.
//

import SwiftUI

final class EditorScrollView: NSScrollView {
  weak var inspectedCoordinator: AttributedEditorView.Coordinator?

  override func reflectScrolledClipView(_ clipView: NSClipView) {
    super.reflectScrolledClipView(clipView)
    inspectedCoordinator?.refreshInspection(scrollOnly: true)
  }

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
    inspectedCoordinator?.refreshInspection()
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
