//
//  ContentView.swift
//  MarkdownEditor
//
//  Created by Dave Coleman on 17/11/2025.
//

import AttributedEditor
import SwiftUI
import BasePrimitives
import ToolKit

struct ContentView: View {
  @Environment(AppHandler.self) private var store
  @Environment(\.document) private var document

  var body: some View {

    @Bindable var store = store

    AttributedEditor(document.text)
      .background(Color.black.secondary)
      .font(.title.weight(.regular))
      .environment(\.insets, CGSize(20, 30))

      .loadString(
        named: "example03",
        fileExtension: "md",
      ) { string in
        if document.wrappedValue.text.isEmpty || document.wrappedValue.text == "Hello" {
          document.wrappedValue.text = string
        }
      }


  }
}

#if DEBUG
#Preview(traits: .size(.narrow)) {
  @Previewable @State var store: AppHandler = .init()
  @Previewable @State var doc: MarkdownDocument = .init(
    text: "Hello"
    //    text: SampleContent.Strings.Markdown.shortMarkdownBasics
  )

  ContentView()
    .environment(store)
    .environment(\.document, $doc)

  //    .onAppear {
  //      let doc = ImportHandler.loadString(named: "exampleLong01", withExtension: "md", bundle: .module)
  //      //      doc.text = store.exampleText()
  //    }
}
#endif
