//
//  Editor+EnvValues.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 19/12/2025.
//

import SwiftUI

extension EnvironmentValues {
  /// Explicit AppKit body font for editing and Markdown styling. When nil,
  /// the editor uses its usual SwiftUI font resolution and fallback.
  @Entry public var editorBaseFont: NSFont? = nil

  /// Preferred fixed-pitch face for code and tables. Size follows the text.
  @Entry public var editorMonospacedFont: NSFont? = nil
  /// Opt into table navigation and formatting on Tab.
  @Entry public var editorTableEditing: Bool = false

  /// Maximum width of the text in points, excluding insets.
  /// A nil value lets the text fill the available width.
  @Entry public var editorMaxTextWidth: CGFloat? = nil

  @Entry public var insets: CGSize = CGSize(width: 10, height: 20)
  @Entry public var overScroll: Int = 20
  
  /// I think this may be a native value, not sure
  @Entry public var lineSpacing: CGFloat = 1.4
  @Entry public var editorOptions: Editor.Options = []
  
}
