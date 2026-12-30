//
//  RegexShape+Range.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 3/1/2026.
//

import AppKit
import CoreTools
@_spi(Internal) import StringTools

extension RegexShape {

  /// Explode a regex match into semantic fragments and their ranges.
  /// This is the *only* place where we cast to concrete regex output types.
  public func fragmentRanges(
    for syntax: Markdown.Syntax,
    from match: Regex<AnyRegexOutput>.Match
  ) throws -> [Fragment: Range<String.Index>]? {
    
    // We use optional chaining (?) because fragmentSubstrings returns an optional.
    // mapValues creates a new dictionary with the same keys but transformed values.
    try fragmentSubstrings(for: syntax, from: match)?.mapValues(\.indexRange)
    
  }

  public func fragmentSubstrings(
    for syntax: Markdown.Syntax,
    from match: Regex<AnyRegexOutput>.Match
  ) throws -> [Fragment: Substring]? {

    switch self {

      // MARK: - Single
      case .single:
        guard let values = match.output.extractValues(as: Single.self) else {
          throw RegexError.failedValueExtraction(for: self)
        }
        return [.content(.single): values]

      // MARK: - Wrap

      case .wrap:
        guard let values = match.output.extractValues(as: Wrap.self) else {
          throw RegexError.failedValueExtraction(for: self)
        }
        return [
          .leading: values.leading,
          .content: values.content,
          .trailing: values.trailing,
        ]

      // MARK: - Prefix
      case .prefix:
        guard let values = match.output.extractValues(as: Prefix.self) else {
          throw RegexError.failedValueExtraction(for: self)
        }

        guard Self.isHeadingMatchValid(for: syntax, prefix: values.prefix) else {
          return nil
        }

        return [
          .prefix: values.prefix,
          .content: values.content,
        ]

      // MARK: - Code Block
      case .codeBlock:
        guard let values = match.output.extractValues(as: CodeBlock.self) else {
          throw RegexError.failedValueExtraction(for: self)
        }

        var fragments: [Fragment: Substring] = [
          .leading: values.leading,
          .content(.code): values.code,
          .trailing: values.trailing,
        ]

        guard let langHint = values.languageHint, !langHint.isEmpty else { return fragments }
        fragments[.metadata(.languageHint)] = langHint

        return fragments

      // MARK: - Image/Link
      case .linkOrImage:
        guard let values = match.output.extractValues(as: LinkOrImage.self) else {
          throw RegexError.failedValueExtraction(for: self)
        }

        let exclam = values.exclamation

        let hasExclamation = exclam?.isEmpty == false
        let isValidImage = syntax.isImage && hasExclamation
        let isValidLink = syntax.isLink && !hasExclamation

        guard isValidImage || isValidLink else {
          return nil
        }

        var fragments: [Fragment: Substring] = [
          .leading:
            values.leading,

          .content(.label):
            values.label,

          .trailing:
            values.trailing,

          .syntax(.syntaxLeadingSecondary):
            values.leadingSecondary,

          .metadata(.url):
            values.url,

          .syntax(.syntaxTrailingSecondary):
            values.trailingSecondary,
        ]

        guard let exclam, !exclam.isEmpty else { return fragments }
        fragments[.metadata(.exclamation)] = exclam

        return fragments

      // MARK: - Callout
      case .callout:
        guard let values = match.output.extractValues(as: Callout.self) else {
          throw RegexError.failedValueExtraction(for: self)
        }

        return [
          .prefix:
            values.prefix,

          .leading:
            values.leading,

          .metadata(.exclamation):
            values.exclamation,

          .content(.label):
            values.label,

          .trailing:
            values.trailing,

          .content(.calloutTitle):
            values.title,

          .content:
            values.content,
        ]
    }
  }
}

extension RegexShape {
}

extension RegexShape {
  static func isHeadingMatchValid(
    for syntax: Markdown.Syntax,
    prefix: Substring
  ) -> Bool {

    guard syntax.isHeading, let level = syntax.headingLevel else { return false }
    let countsSame = prefix.count == level
    DebugString {
      Indented("Verifying count of '#' characters for \(syntax.name)") {
        Labeled("Prefix string", value: prefix)
        Labeled("Prefix character count", value: prefix.count)
        Labeled("Syntax declared count", value: syntax.headingLevel)
        Labeled("Do they match?", value: countsSame)
      }
    }
    return countsSame
  }
}
