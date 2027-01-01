//
//  Support+Default.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 2/1/2026.
//

import AppKit

extension Supported {
  public static var `default`: Supported {
    let syntax: [Markdown.Syntax] = [
      .heading(level: 1),
      .heading(level: 2),
      .heading(level: 3),

      .italic,
      .bold,
      .inlineCode,
      .htmlComment,
      .codeBlock,
      .table,
      .image,
    ]

    let attributes: [NSAttributedString.Key] = [
      .foregroundColor,
      .fontTraits,
      .font,
      .strikethroughColor,
      .strikethroughStyle,
    ]

    return Supported(
      syntax: syntax,
      attributes: attributes
    )
  }

}
