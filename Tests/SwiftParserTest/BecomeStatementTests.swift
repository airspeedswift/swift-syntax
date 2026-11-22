//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2026 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

@_spi(RawSyntax) @_spi(ExperimentalLanguageFeatures) import SwiftParser
@_spi(RawSyntax) @_spi(ExperimentalLanguageFeatures) import SwiftSyntax
import SwiftSyntaxBuilder
import XCTest

final class BecomeStatementTests: ParserTestCase {
  override var languageFeatures: Parser.LanguageFeatures {
    return .becomeStatements
  }

  func testBecomeCall() {
    assertParse(
      """
      become f(x)
      """,
      substructure: BecomeStmtSyntax(
        expression: FunctionCallExprSyntax(
          calledExpression: DeclReferenceExprSyntax(baseName: "f"),
          leftParen: .leftParenToken(),
          arguments: [LabeledExprSyntax(expression: DeclReferenceExprSyntax(baseName: "x"))],
          rightParen: .rightParenToken()
        )
      )
    )
  }

  func testBecomeTry() {
    assertParse(
      """
      become try f()
      """,
      substructure: BecomeStmtSyntax(
        expression: TryExprSyntax(
          expression: FunctionCallExprSyntax(
            calledExpression: DeclReferenceExprSyntax(baseName: "f"),
            leftParen: .leftParenToken(),
            arguments: [],
            rightParen: .rightParenToken()
          )
        )
      )
    )
  }

  func testMisplacedTryBecome() {
    assertParse(
      """
      1️⃣try become f()
      """,
      substructure: BecomeStmtSyntax(
        UnexpectedNodesSyntax([Syntax(TokenSyntax.keyword(.try))]),
        expression: TryExprSyntax(
          tryKeyword: .keyword(.try, presence: .missing),
          expression: FunctionCallExprSyntax(
            calledExpression: DeclReferenceExprSyntax(baseName: "f"),
            leftParen: .leftParenToken(),
            arguments: [],
            rightParen: .rightParenToken()
          )
        )
      ),
      diagnostics: [
        DiagnosticSpec(
          message: "'try' must be placed on the tail-called expression",
          fixIts: ["move 'try' after 'become'"]
        )
      ],
      fixedSource: """
        become try f()
        """
    )
  }

  func testBecomeTableDispatch() {
    assertParse(
      """
      become table[i](&c)
      """,
      substructure: BecomeStmtSyntax(
        expression: FunctionCallExprSyntax(
          calledExpression: SubscriptCallExprSyntax(
            calledExpression: DeclReferenceExprSyntax(baseName: "table"),
            arguments: [LabeledExprSyntax(expression: DeclReferenceExprSyntax(baseName: "i"))]
          ),
          leftParen: .leftParenToken(),
          arguments: [
            LabeledExprSyntax(
              expression: InOutExprSyntax(expression: DeclReferenceExprSyntax(baseName: "c"))
            )
          ],
          rightParen: .rightParenToken()
        )
      )
    )
  }

  func testBecomeSpaceThenParen() {
    // As for 'then': a space before '(' makes 'become' the keyword.
    assertParse(
      """
      become (f)(x)
      """,
      substructure: BecomeStmtSyntax(
        expression: FunctionCallExprSyntax(
          calledExpression: TupleExprSyntax(
            elements: [LabeledExprSyntax(expression: DeclReferenceExprSyntax(baseName: "f"))]
          ),
          leftParen: .leftParenToken(),
          arguments: [LabeledExprSyntax(expression: DeclReferenceExprSyntax(baseName: "x"))],
          rightParen: .rightParenToken()
        )
      )
    )
  }

  // Uses of an identifier named 'become' keep their meaning.

  func testIdentifierCall() {
    assertParse(
      """
      become(x)
      """,
      substructure: FunctionCallExprSyntax(
        calledExpression: DeclReferenceExprSyntax(baseName: .identifier("become")),
        leftParen: .leftParenToken(),
        arguments: [LabeledExprSyntax(expression: DeclReferenceExprSyntax(baseName: "x"))],
        rightParen: .rightParenToken()
      )
    )
  }

  func testIdentifierMember() {
    assertParse(
      """
      become.x
      """,
      substructure: MemberAccessExprSyntax(
        base: DeclReferenceExprSyntax(baseName: .identifier("become")),
        declName: DeclReferenceExprSyntax(baseName: "x")
      )
    )
  }

  func testIdentifierAssignment() {
    assertParse(
      """
      become = 1
      """,
      substructure: DeclReferenceExprSyntax(baseName: .identifier("become"))
    )
  }

  func testIdentifierAlone() {
    assertParse(
      """
      become
      """,
      substructure: DeclReferenceExprSyntax(baseName: .identifier("become"))
    )
  }

  func testIdentifierTrailingClosure() {
    assertParse(
      """
      become { x }
      """,
      substructure: FunctionCallExprSyntax(
        calledExpression: DeclReferenceExprSyntax(baseName: .identifier("become")),
        arguments: [],
        trailingClosure: ClosureExprSyntax(
          statements: [CodeBlockItemSyntax(item: .expr(ExprSyntax(DeclReferenceExprSyntax(baseName: "x"))))]
        )
      )
    )
  }

  func testDisabled() {
    // Without the feature, 'become f()' is two expressions.
    assertParse(
      """
      become1️⃣ f()
      """,
      diagnostics: [
        DiagnosticSpec(
          message: "consecutive statements on a line must be separated by newline or ';'",
          fixIts: [
            "insert newline",
            "insert ';'",
          ]
        )
      ],
      fixedSource: """
        become
        f()
        """,
      languageFeatures: []
    )
  }
}
