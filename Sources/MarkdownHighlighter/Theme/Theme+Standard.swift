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
        //        roles.set(.content, style: StyleToken(colour: .grey(0.8)))
        roles.set(.syntax, style: StyleToken(colour: .defaultSyntaxColour))
        roles.set(.metadata, style: StyleToken(colour: .link))
      }

      Syntax(.image) { roles in
        //        roles.set(.content, style: StyleToken(colour: .grey(0.8)))
        roles.set(.syntax, style: StyleToken(colour: .defaultSyntaxColour))
        roles.set(.metadata, style: StyleToken(colour: .link))
      }

      Syntax(.codeBlock) { roles in
        roles.set(.content, style: StyleToken(colour: .secondary, font: .monoSpace))
      }

      Syntax(.inlineCode) { roles in
        roles.set(.content, style: StyleToken(colour: .brown, font: .monoSpace, fontScale: 0.94))
      }

      Syntax(.highlight) { roles in
        roles.set(.content, style: StyleToken(colour: .blue))
        roles.set(.syntax, style: StyleToken(colour: .cyan))
      }

      Syntax(.strikethrough) { roles in
        roles.set(.content, style: StyleToken(colour: .gray, decoration: .default))
        //        roles.set(.syntax, style: StyleToken(colour: .red, font: .monoSpace))
      }

      //      Headings { _, roles in
      //        roles.set(.content, style: StyleToken(colour: .primary, font: .bold))
      //      }

      //            Headings { level, roles in
      //
      //              switch level {
      //                case 1:
      //                  roles.set(.content, style: StyleToken(colour: .primary, fontScale: 2.0))
      //
      //                case 2:
      //                  roles.set(.content, style: StyleToken(colour: .pink, fontScale: 1.5))
      //
      //                default: roles.set(.content, style: StyleToken(colour: .green, fontScale: 1.5))
      //              }
      //
      //            }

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
            font: [.monoSpace],
            fontScale: scale
          )
        )
      }

    }
  }
}
