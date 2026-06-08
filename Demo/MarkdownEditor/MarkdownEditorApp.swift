//
//  MarkdownEditorApp.swift
//  MarkdownEditor
//
//  Created by Dave Coleman on 17/11/2025.
//

import SwiftUI
import ToolKit

@main
struct MarkdownEditorApp: App {

  @State private var store = AppHandler()
  var body: some Scene {
    DocumentGroup(newDocument: MarkdownDocument(text: "Hello")) { file in
      ContentView()
        .environment(store)
        //        .environment(\.popup, popup)
        .readModifierKeys()
        .environment(\.document, file.$document)
        .focusedSceneValue(\.document, file.$document)
      //        .focusedSceneValue(\.documentURL, file.fileURL)
    }
  }
}
