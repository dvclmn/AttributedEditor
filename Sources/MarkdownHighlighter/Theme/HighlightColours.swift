//
//  HighlightColours.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 19/11/2025.
//

import AppKit
import CoreTools
import ColourTools

extension MarkdownTheme {
  public enum HighlightColours: String, Sendable {
    case blue
    case purple
    case orange
    case yellow
    case green
    case red
  }
}
extension MarkdownTheme.HighlightColours {

  /// Colour for the `==` syntax characters
  public var syntax: ColourDescriptor {
    ColourDescriptor.gray
//    ColourDescriptor.mix(contrastColour, .gray, 0.3, opacity: 0.3)
  }

  /// The highlighted text content
  public var content: ColourDescriptor {
    ColourDescriptor.system(contrastColour)
  }

  /// Text background colour
  public var colourBG: ColourDescriptor {
    ColourDescriptor.system(colourMain, opacity: 0.2)
  }

  public var colourMain: SystemColour {
    SystemColour(rawValue: rawValue) ?? .primary
  }

  public var contrastColour: SystemColour {
    switch self {
      case .blue: .cyan
      case .purple: .mint
      case .orange: .yellow
      case .yellow: .primary
      case .green: .teal
      case .red: .orange
    }
  }
}
