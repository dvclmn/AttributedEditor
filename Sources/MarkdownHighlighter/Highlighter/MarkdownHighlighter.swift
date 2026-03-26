//
//  MarkdownHighlighter.swift
//  BaseHelpers
//
//  Created by Dave Coleman on 15/11/2025.
//

import AppKit
import BasePrimitives

package final class MarkdownHighlighter {
  public var supported: Supported = .default

  public init() {}

  /// Build attributed ranges for applying to the text in the Editor
  package func buildStyles(in text: String, isDebugging: Bool = false) throws -> MarkdownRuns {

    var runs: MarkdownRuns = []

    for syntax in supported.syntax {

      if isDebugging {
        print("🪛 Building styles for \(syntax.name)")
      }

      let pattern = syntax.pattern

      guard let pattern else {
        throw SyntaxError.noRegexPattern
      }

      let matches = text.matches(of: pattern)

      if isDebugging {
        print("🔎 Found \(matches.count) match(es) in the provided text for \(syntax.name).")
      }
      //      print("Provided text:\n\(text)")

      //      for (matchIndex, match) in matches.enumerated() {
      for match in matches {

        let fragmentRanges = try syntax.regexShape.fragmentRanges(for: syntax, from: match)

        guard let fragmentRanges else { continue }
//        guard !fragmentRanges.isEmpty else { continue }
        
        //        for (fragmentIndex, (fragment, range)) in fragmentRanges.enumerated() {
        for (fragment, range) in fragmentRanges {

          /// Don't want to even bother creating a Run, if the range is empty
          guard !range.isEmpty else { continue }

          //          let rangeCount = text.distance(from: range.lowerBound, to: range.upperBound)
          //          if range.lowerBound

          let newRun = SyntaxRun(
            syntax: syntax,
            fragment: fragment,
            range: range
          )

          //          print(
          //            """
          //            🏃 Created new run. Match \(matchIndex + 1)/\(matches.count), Fragment \(fragmentIndex + 1)/\(fragmentRanges.count).
          //            \(newRun.debugPreview(in: text))
          //            """
          //          )

          if isDebugging {
            print("🏃 Created new run:\n\(newRun.debugPreview(in: text))")
          }
          runs.append(newRun)
        }
      }
    }

    return runs
  }
}
