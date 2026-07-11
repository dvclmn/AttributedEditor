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

public struct StyleToken: Sendable, Hashable {

  public var foreground: ColourDescriptor?
  public var fontTraits: FontTraits?

  public var background: BackgroundStyle?
  public var decoration: TextDecoration?

  public init(
    colour: ColourDescriptor? = nil,
    font: NSFontDescriptor.SymbolicTraits = [],
    fontScale: CGFloat = 1,
    background: BackgroundStyle? = nil,
    decoration: TextDecoration? = nil
  ) {
    self.foreground = colour
    self.fontTraits = FontTraits(font, sizeScale: fontScale)
    self.background = background
    self.decoration = decoration
  }
}

extension StyleToken {
  static var `default`: StyleToken { .init() }
//  static var syntaxDefaultColour: StyleToken { .init(colour: .grey(0.3)) }
  
  var nsColour: NSColor? { foreground?.nsColor }
  
//  func addStrikeStylesIfNeeded(_ attrs: inout NSTextAttributes) {
//    self.decoration?.setTextDecoration(.strikethrough, attrs: &attrs)
//  }
}

extension StyleToken {
  public enum BackgroundStyle: Hashable, Sendable {
    case none
    case roundedRect(ColourDescriptor, cornerRadius: CGFloat)
    case highlight(ColourDescriptor)
  }
}
