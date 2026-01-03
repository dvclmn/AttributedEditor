//
//  Theme+Builder.swift
//  AttributedEditor
//
//  Created by Dave Coleman on 29/12/2025.
//

@resultBuilder
public struct ThemeBuilder {
  public static func buildBlock(
    _ components: [SyntaxRoleDef]...
  ) -> [SyntaxRoleDef] {
    components.flatMap(\.self)
  }

  public static func buildArray(
    _ components: [[SyntaxRoleDef]]
  ) -> [SyntaxRoleDef] {
    components.flatMap(\.self)
  }
}

public struct SyntaxRoleDef {
  var syntax: Markdown.Syntax
  var roles: StyleRoles

  init(_ syntax: Markdown.Syntax, roles: StyleRoles) {
    self.syntax = syntax
    self.roles = roles
  }
}

func Syntax(
  _ syntax: [Markdown.Syntax],
  build: (inout StyleRoles) -> Void
) -> [SyntaxRoleDef] {
  var roles = StyleRoles()
  build(&roles)

  var defs: [SyntaxRoleDef] = []

  for syn in syntax {
    defs.append(SyntaxRoleDef(syn, roles: roles))
  }
  return defs
}

func Syntax(
  _ syntax: Markdown.Syntax...,
  build: (inout StyleRoles) -> Void
) -> [SyntaxRoleDef] {
  Syntax(syntax, build: build)
}

func Headings(
  build: (Int, inout StyleRoles) -> Void
) -> [SyntaxRoleDef] {
  
  Markdown.Syntax.allHeadings.compactMap { syntax in
    guard let level = syntax.headingLevel else { return nil }
    
    var roles = StyleRoles()
    build(level, &roles)
    
    return SyntaxRoleDef(syntax, roles: roles)
  }
}


//func Headings(build: (Int, inout StyleRoles) -> Void) -> [SyntaxRoleDef] {
//  let defs: [SyntaxRoleDef]
//  for heading in Markdown.Syntax.allHeadings {
//    guard let level = heading.headingLevel else { continue }
//    let newDef = SyntaxRoleDef(heading, roles: <#T##StyleRoles#>)
//    defs.append(<#T##newElement: SyntaxRoleDef##SyntaxRoleDef#>)
////    Syntax(heading, build: build(level, ))
//  }
//}
