//
//  Theme+Resolver.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 27/12/2025.
//

import AppKit
import CoreTools
import StringTools
import ViewTools

package struct ThemeResolver {

  let theme: MarkdownTheme
  let supported: Supported
  let monospacedFont: NSFont?

  package init(
    theme: MarkdownTheme,
    supported: Supported,
    monospacedFont: NSFont? = nil,
  ) {
    self.monospacedFont = monospacedFont
    self.theme = theme
    self.supported = supported
  }
}

extension ThemeResolver {
  static func fallbackMonospacedFont(of size: CGFloat) -> NSFont {
    .monospacedSystemFont(ofSize: size, weight: .regular)
  }
  /// Each scale is relative to the enclosing font. Inner colours override
  /// outer colours, while bold and italic survive a change of typeface.
  @MainActor
  package func attributes(
    for span: StyleSpan,
    using base: NSFont,
  ) -> NSTextAttributes {

    func fixedFace(size: CGFloat) -> NSFont {
      let preferred = monospacedFont?.isFixedPitch == true ? monospacedFont : base
      if let preferred, preferred.isFixedPitch {
        if preferred.pointSize == size { return preferred }
        if let resized = NSFont(descriptor: preferred.fontDescriptor, size: size) { return resized }
      }
      return Self.fallbackMonospacedFont(of: size)
    }
    var font = base
    var tableFont: NSFont?
    var attributes = NSTextAttributes()

    for layer in span.layers {
      
      let token = theme.styleToken(for: layer.syntax, role: layer.role)
      attributes.merge(theme.textAttributes(for: token)) { _, inner in inner }
      // All cell padding, delimiters and nested spans must share one advance.
      if tableFont != nil { continue }
      if layer.syntax == .table {
        tableFont = fixedFace(size: font.pointSize)
        attributes[.ligature] = 0
        attributes[.kern] = 0
        continue
      }
      let face = token.typeface == .monospaced ? fixedFace(size: font.pointSize) : font
      guard let adjusted = token.fontTraits?.constructFont(using: face) else { continue }
      let inherited = font.fontDescriptor.symbolicTraits.intersection([.bold, .italic, .monoSpace])
      let descriptor = adjusted.fontDescriptor
      let combined = descriptor.symbolicTraits.union(inherited)
      font =
        NSFont(descriptor: descriptor.withSymbolicTraits(combined), size: adjusted.pointSize)
        ?? adjusted
      if token.typeface == .monospaced {
        // A named regular face may keep its PostScript name even after a
        // descriptor trait change. Ask for the family's actual bold/italic face.
        var fixed = fixedFace(size: adjusted.pointSize)
        if combined.contains(.bold) {
          fixed = NSFontManager.shared.convert(fixed, toHaveTrait: .boldFontMask)
        }
        if combined.contains(.italic) {
          fixed = NSFontManager.shared.convert(fixed, toHaveTrait: .italicFontMask)
        }
        font =
          fixed.isFixedPitch && fixed.familyName == face.familyName
          ? fixed : fixedFace(size: adjusted.pointSize)
      }
    }
    attributes[.font] = tableFont ?? font
    return attributes
  }


}
