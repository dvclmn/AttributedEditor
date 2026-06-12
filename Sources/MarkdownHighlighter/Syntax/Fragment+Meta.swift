//
//  Fragment+Meta.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 8/6/2026.
//

extension Fragment {
  public enum Meta: String, CaseIterable, Identifiable, Hashable, Sendable {
    case content
    case syntax
    case metadata
  }

  init(fromMeta meta: Fragment.Meta) {
    self =
      switch meta {
        case .content: .content()
        case .syntax: .syntax()
        case .metadata: .metadata()
      }
  }
}

extension Fragment.Meta {

  init(_ parent: Fragment) {
    self =
      switch parent {
        case .content: .content
        case .syntax: .syntax
        case .metadata: .metadata
      }
  }

  public var id: String { rawValue }

  var name: String {
    switch self {
      case .content: "Content"
      case .syntax: "Syntax"
      case .metadata: "Metadata"
    }
  }

  var parent: Fragment {
    .init(fromMeta: self)
  }

}

extension Fragment.Meta: CustomStringConvertible {
  public var description: String { self.name }
}
