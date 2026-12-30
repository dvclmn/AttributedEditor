//
//  Theme+Defaults.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 29/12/2025.
//

import AppKit

extension MarkdownTheme {

  public var textColour: NSColor { NSColor(.primary) }

  func defaultToken(for role: StyleRole) -> StyleToken {
    switch role {
      case .content: StyleToken(colour: .primary)
      case .syntax: StyleToken(colour: .secondary, font: .monoSpace)
      case .metadata: StyleToken(colour: .secondary)
    }
  }

}
