// swift-tools-version: 6.2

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
    .package(url: "https://github.com/dvclmn/ToolKit", .upToNextMinor(from: "0.2.0")),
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
        .local(.editorCore),
        .local(.markdown),
        .extDependency(.basePrimitives),
      ],
    ),

    .target(
      name: "EditorCore",
      dependencies: [
        .local(.markdown),
        .extDependency(.basePrimitives),
        .extDependency(.nsui),
        .extDependency(.glyph),
      ],
    ),

    .target(
      name: "MarkdownHighlighter",
      dependencies: [
        .extDependency(.basePrimitives),
        .extDependency(.baseMacros),
      ],
    ),

    // MARK: - Tests
    .testTarget(
      name: "EditorTests",
      dependencies: [
        .local(.editorCore),
        .local(.markdown),
      ],
    ),
  ],
)

extension Target.Dependency {

  static func local(_ baseModule: PackageModule) -> Self {
    .target(name: baseModule.name)
  }

  static func extDependency(_ dependency: ExternalDependency) -> Self {
    .product(
      name: dependency.reference.0,
      package: dependency.reference.1 ?? dependency.reference.0,
    )
  }
}

enum PackageModule {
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
  //  case baseMacros
  case nsui
  case glyph
  
  var reference: (String, String?) {
    switch self {
      case .coreTools: ("CoreTools", "ToolKit")
      case .nsui: ("NSUI", nil)
      case .glyph: ("Glyph", nil)
    }
  }

  /// If different to product name
//  var product: String? {
//    switch self {
//      case .coreTools: "CoreTools"
//      case .baseMacros: "BaseMacros"
//      case .nsui: nil
//      case .glyph: nil
//    }
//  }
//  var package: String {
//    switch self {
//      case .coreTools: "CoreTools"
////      case .basePrimitives, .baseMacros: "BaseHelpers"
//      case .nsui: "NSUI"
//      case .glyph: "Glyph"
//
//    }
//  }
}
