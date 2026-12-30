//
//  Behaviour+Common.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 16/11/2025.
//

import AppKit

// MARK: - Text Input Behavior Protocol

/// Protocol defining custom typing behaviors that can intercept and modify input
public protocol TextInputBehavior {
  /// Handles a key press event and returns true if it handled the input (preventing default behavior)
  func handleKeyPress(
    character: String,
    textView: NSTextView,
    selectedRange: NSRange
  ) -> Bool
}
