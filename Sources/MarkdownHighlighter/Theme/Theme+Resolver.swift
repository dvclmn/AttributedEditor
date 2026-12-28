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
  package init(
    theme: MarkdownTheme,
    supported: Supported
  ) {
    self.theme = theme
    self.supported = supported
  }
}

extension ThemeResolver {
  /// Each scale is relative to the enclosing font. Inner colours override
  /// outer colours, while bold and italic survive a change of typeface.
  @MainActor
  package func attributes(for span: StyleSpan, using base: NSFont) -> NSTextAttributes {
    var font = base
    var attributes = NSTextAttributes()
    for layer in span.layers {
      let token = theme.styleToken(for: layer.syntax, role: layer.role)
      attributes.merge(theme.textAttributes(for: token)) { _, inner in inner }
      guard let adjusted = token.fontTraits?.constructFont(using: font) else { continue }
      let inherited = font.fontDescriptor.symbolicTraits.intersection([.bold, .italic, .monoSpace])
      let descriptor = adjusted.fontDescriptor
      let combined = descriptor.symbolicTraits.union(inherited)
      font = NSFont(descriptor: descriptor.withSymbolicTraits(combined), size: adjusted.pointSize)
        ?? adjusted
    }
    attributes[.font] = font
    return attributes
  }
}
