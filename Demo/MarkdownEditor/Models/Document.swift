//
//  MarkdownEditorDocument.swift
//  MarkdownEditor
//
//  Created by Dave Coleman on 17/11/2025.
//

import SwiftUI
import UniformTypeIdentifiers

extension UTType {
  nonisolated static var markdown: UTType {
    UTType(importedAs: "net.daringfireball.markdown")
  }
}

nonisolated struct MarkdownDocument: FileDocument {
  var text: String

  init(text: String) {
    self.text = text
  }

  static let readableContentTypes = [
    .markdown,
    UTType(importedAs: "com.example.plain-text"),
  ]

  init(configuration: ReadConfiguration) throws {
    guard let data = configuration.file.regularFileContents,
      let string = String(data: data, encoding: .utf8)
    else {
      throw CocoaError(.fileReadCorruptFile)
    }
    text = string
  }

  func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
    let data = text.data(using: .utf8)!
    return .init(regularFileWithContents: data)
  }
}
