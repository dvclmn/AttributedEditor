//
//  AppHandler.swift
//  MarkdownEditor
//
//  Created by Dave Coleman on 17/11/2025.
//

import SwiftUI
import ToolKit

@Observable
final class AppHandler {

}

extension AppHandler {
  func exampleText() -> String {
    let text = try? ImportHandler.loadString(
      named: "example01",
      withExtension: "md",
    )
    return text ?? "Unable to find text"
  }
}
