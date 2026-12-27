//
//  AttributedEditor.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 17/11/2025.
//

import CoreTools
import EditorCore
import MarkdownHighlighter
import SwiftUI

public struct AttributedEditor: View {

  @Binding var text: String

  public init(_ text: Binding<String>) {
    self._text = text
  }

  public var body: some View {

    AttributedEditorView(text: $text)

  }
}

#Preview(traits: .size(.normal)) {
  @Previewable @State var text: String = SampleContent.Strings.paragraphsWithCode[1]
  AttributedEditor($text)
}
