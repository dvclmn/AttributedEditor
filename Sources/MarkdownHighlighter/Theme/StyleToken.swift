//
//  Theme+Token.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 20/11/2025.
//

import AppKit
import CoreTools
import StringTools
import ColourTools
import ViewTools

public enum Typeface: Hashable, Sendable {
  case inherited
  case monospaced
}

public struct StyleToken: Sendable, Hashable {

  public var foreground: ColourDescriptor?
  public var typeface: Typeface
  public var fontTraits: FontTraits?

  public var background: BackgroundStyle?
  public var decoration: TextDecoration?

  public init(
    colour: ColourDescriptor? = nil,
    typeface: Typeface = .inherited,
    font: NSFontDescriptor.SymbolicTraits = [],
    fontScale: CGFloat = 1,
    background: BackgroundStyle? = nil,
    decoration: TextDecoration? = nil
  ) {
    self.foreground = colour
    self.typeface = font.contains(.monoSpace) ? .monospaced : typeface
    self.fontTraits = FontTraits(font, sizeScale: fontScale)
    self.background = background
    self.decoration = decoration
  }
}

extension StyleToken {
  static var `default`: StyleToken { .init() }
  
  var nsColour: NSColor? { foreground?.nsColor }
  
}

extension StyleToken {
  public enum BackgroundStyle: Hashable, Sendable {
    case none
    case roundedRect(ColourDescriptor, cornerRadius: CGFloat)
    case highlight(ColourDescriptor)
  }
}
