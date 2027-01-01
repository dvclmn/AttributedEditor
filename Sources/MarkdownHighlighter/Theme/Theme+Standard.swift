//
//  Theme+Standard.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 20/11/2025.
//

import Foundation

extension MarkdownTheme {
  public static let `default`: Self = .standard

  public static var standard: Self {
    MarkdownTheme {

      Syntax(.bold) { roles in
        roles.set(.content, style: StyleToken(colour: .primary, font: .bold))
      }

      Syntax(.italic) { roles in
        roles.set(.content, style: StyleToken(colour: .primary, font: .italic))
      }

      Syntax(.boldItalic) { roles in
        roles.set(.content, style: StyleToken(colour: .primary, font: [.bold, .italic]))
      }

      Syntax(.link) { roles in
        roles.set(.syntax, style: StyleToken(colour: .orange))
        roles.set(.metadata, style: StyleToken(colour: .link))
      }

      Syntax(.image) { roles in
        roles.set(.syntax, style: StyleToken(colour: .secondary))
        roles.set(.metadata, style: StyleToken(colour: .link))
      }

      Syntax(.table) { roles in
        roles.set(.content, style: StyleToken(colour: .primary, typeface: .monospaced))
        roles.set(.syntax, style: StyleToken(colour: .secondary, typeface: .monospaced))
        roles.set(.metadata, style: StyleToken(colour: .tertiary, typeface: .monospaced))
      }

      Syntax(.codeBlock) { roles in
        roles.set(.syntax, style: StyleToken(colour: .secondary, typeface: .monospaced))
        roles.set(.metadata, style: StyleToken(colour: .secondary, typeface: .monospaced))
        roles.set(.content, style: StyleToken(colour: .brown, typeface: .monospaced))
      }

      Syntax(.inlineCode) { roles in
        roles.set(.syntax, style: StyleToken(colour: .secondary, typeface: .monospaced))
        roles.set(.content, style: StyleToken(colour: .brown, typeface: .monospaced))
      }

      Syntax(.highlight) { roles in
        roles.set(.content, style: StyleToken(colour: .blue))
        roles.set(.syntax, style: StyleToken(colour: .cyan))
      }

      Syntax(.strikethrough) { roles in
        roles.set(.content, style: StyleToken(colour: .gray, decoration: .default))
      }

      Syntax(.htmlComment) { roles in
        roles.set(.syntax, style: StyleToken(colour: .secondary, typeface: .monospaced))
        roles.set(.content, style: StyleToken(colour: .secondary, typeface: .monospaced))
      }

      Headings {
        level,
        roles in
        let maxScale = 1.4
        let minScale = 1.0
        let levelOffset = min(level, 6) - 1
        
        let step = (maxScale - minScale) / 5  // 5 steps between level 1 and 6
        
        let scale = maxScale - CGFloat(levelOffset) * step
        roles.set(
          .content,
          style: StyleToken(
            colour: .primary,
            font: [.bold],
            fontScale: scale
          )
        )
        roles.set(
          .syntax,
          style: StyleToken(
            colour: .gray,
            fontScale: scale
          )
        )
      }

    }
  }
}
