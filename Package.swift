// swift-tools-version: 6.3

import CompilerPluginSupport
import PackageDescription

let package = Package(
  name: "AttributedEditor",
  platforms: [
    .macOS("14.0")
  ],
  products: [
    .library(
      name: "AttributedEditor",
      targets: [
        "AttributedEditor",
        "EditorCore",
        "MarkdownHighlighter",
      ],
    )
  ],
  dependencies: [
    .package(url: "https://github.com/dvclmn/ToolKit", from: "0.3.0"),
    .package(url: "https://github.com/mattmassicotte/nsui", from: "1.3.0"),
    .package(url: "https://github.com/ChimeHQ/Glyph", branch: "main"),
    //    .package(url: "https://github.com/ChimeHQ/Rearrange", from: "2.0.0"),
    //    .package(url: "https://github.com/ChimeHQ/Lowlight", branch: "main"),
    //    .package(url: "https://github.com/ChimeHQ/ThemePark", branch: "main"),

  ],
  targets: [
    .target(
      name: "AttributedEditor",
      dependencies: [
        .module(.editorCore),
        .module(.markdown),
        .extDependency(.coreTools),
      ],
    ),

    .target(
      name: "EditorCore",
      dependencies: [
        .module(.markdown),
        .extDependency(.coreTools),
        .extDependency(.nsui),
        .extDependency(.glyph),
      ],
    ),

    .target(name: "MarkdownParsing"),

    .target(
      name: "MarkdownHighlighter",
      dependencies: [
        "MarkdownParsing",
        .extDependency(.coreTools),
        .extDependency(.colourTools),
        .extDependency(.viewTools),
      ],
    ),

    // MARK: - Tests
    .testTarget(
      name: "EditorTests",
      dependencies: [
        "MarkdownParsing",
        .module(.editorCore),
        .module(.markdown),
      ],
    ),
  ],
)

extension Target.Dependency {

  static func module(_ name: InternalModule) -> Self {
    .target(name: name.name)
  }

  static func extDependency(_ dependency: ExternalDependency) -> Self {
    .product(
      name: dependency.reference.0,
      package: dependency.reference.1 ?? dependency.reference.0,
    )
  }
}

enum InternalModule {
  case attributedEditor
  case editorCore
  case markdown

  var name: String {
    switch self {
      case .attributedEditor: return "AttributedEditor"
      case .editorCore: return "EditorCore"
      case .markdown: return "MarkdownHighlighter"
    }
  }
}
enum ExternalDependency {
  case coreTools
  case colourTools
  case viewTools
  case nsui
  case glyph

  var reference: (String, String?) {
    switch self {
      case .coreTools: ("CoreTools", "ToolKit")
      case .colourTools: ("ColourTools", "ToolKit")
      case .viewTools: ("ViewTools", "ToolKit")
      case .nsui: ("NSUI", nil)
      case .glyph: ("Glyph", nil)
    }
  }
}
