//
//  File.swift
//
//
//  Created by Dave Coleman on 10/8/2024.
//

import CoreTools
import SwiftUI

public enum Markdown {}

/// For RegexShape, go to ``Markdown/Syntax/regexShape``
extension Markdown {

  public enum Syntax: CaseIterable, Identifiable, Equatable, Hashable, Sendable {

    public static var allCases: [Markdown.Syntax] {
      let base: [Markdown.Syntax] = [
        .bold,
        .italic,
        .boldItalic,
        .inlineCode,
        .codeBlock,
        .table,
        .list,
        .quoteBlock(level: 1),
        .quoteBlock(level: 2),
        .quoteBlock(level: 3),
        .callout,
        .strikethrough,
        .highlight,
        .link,
        .image,
        .horizontalRule,
      ]
      return allHeadings + base
    }

    case heading(level: Int)
    case bold
    case italic
    case boldItalic
    case inlineCode
    case codeBlock
    case table
    case list
    case quoteBlock(level: Int)
    case callout
    case strikethrough
    case highlight
    case link
    case image
    case horizontalRule
    case htmlComment

    // Colour literal?

  }
}

extension Markdown.Syntax {
  nonisolated public var id: String { name }

  public static var allHeadings: [Markdown.Syntax] {
    [
      .heading(level: 1),
      .heading(level: 2),
      .heading(level: 3),
      .heading(level: 4),
      .heading(level: 5),
      .heading(level: 6),
    ]
  }

  public var name: String {
    switch self {
      case .heading(let level): "Heading \(level)"
      case .bold: "Bold"
      case .italic: "Italic"
      case .boldItalic: "Bold Italic"
      case .inlineCode: "Inline code"
      case .codeBlock: "Code block"
      case .table: "Table"
      case .list: "List"
      case .callout: "Callout"
      case .strikethrough: "Strikethrough"
      case .highlight: "Highlight"
      case .link: "Link"
      case .image: "Image"
      case .horizontalRule: "Horizontal rule"
      case .quoteBlock(let level): "Quote block \(level)"
      case .htmlComment: "HTML Comment"
    }
  }

  public var headingLevel: Int? {
    switch self {
      case .heading(let level): level
      default: nil
    }
  }

  //  public var isCode: Bool {
  //    switch self {
  //      case .inlineCode, .codeBlock, .htmlComment: true
  //      default: false
  //    }
  //  }

  public var drawsBackground: Bool {
    switch self {
      case .codeBlock, .inlineCode, .callout, .quoteBlock: true
      default: false
    }
  }

  var isImage: Bool {
    guard case .image = self else { return false }
    return true
  }

  var isLink: Bool {
    guard case .link = self else { return false }
    return true
  }

  var isHeading: Bool {
    guard case .heading = self else { return false }
    return true
  }
}

extension Markdown.Syntax: CustomStringConvertible {
  public var description: String { name }
}
