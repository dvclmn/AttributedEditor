//
//  EnvironmentValues.swift
//  MarkdownEditor
//
//  Created by Dave Coleman on 17/11/2025.
//

import SwiftUI

extension EnvironmentValues {
  @Entry var document: Binding<MarkdownDocument> = .constant(.init(text: ""))
}

/// Focused value, similar to Environment value, just for
/// `MenuCommands`, as Env value doesn't work for that
extension FocusedValues {
  @Entry var document: Binding<MarkdownDocument>? = nil
  @Entry var documentURL: URL? = nil
}
