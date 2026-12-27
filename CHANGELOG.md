# Changelog

## 1.2.2 - 2026-12-27

Updates the README and the pub.dev package details. There are no code changes.

### Changed

- The README has a table showing which releases work with `flutter_markdown_plus` 1.x and 2.x, and which Flutter versions they need.
- The first README example now keeps GitHub Flavored Markdown features such as tables, code blocks and strikethrough alongside LaTeX.
- The README has an install command, a list of the supported delimiters, and a maintainers section.
- The pub.dev page now has repository and issue tracker links, topics and a screenshot.

## 1.2.1

- Widened the `flutter_markdown_plus` constraint from `^1.1.0` to `>=1.1.0 <3.0.0`, so this package can be used with `flutter_markdown_plus` 2.0.0, which supports `package:material_ui` and `package:cupertino_ui`.
  - The minimum supported versions are unchanged at Flutter `>=3.35.0` and Dart `^3.9.0`. `flutter_markdown_plus` 2.0.0 itself needs Flutter `>=3.47.0`, so apps on Flutter 3.35 to 3.46 continue resolving `flutter_markdown_plus` 1.1.x or 1.2.x.

## 1.2.0

- Inline LaTeX now stays on the same line as the surrounding text. It is rendered with `Text.rich` instead of a bare `SingleChildScrollView`, which used to push the text on either side onto separate lines (#24; thanks to @frdteknikelektro for the fix in #14).
  - Inline formulas wider than the available space still scroll horizontally, so they do not overflow narrow columns.
  - The ambient text scale is applied once to inline formulas and to the fallback shown when a formula cannot be parsed. An explicit `textScaleFactor` on `LatexElementBuilder` now multiplies the ambient text scale for inline formulas; display formulas still use the value as given.
- Added support for multiline `\[ ... \]` display formulas, such as `\begin{aligned} ... \end{aligned}` (#26, resolves #11; thanks to @FuadEfendi for the report and for #12).
  - In a multiline block, the opening `\[` and the closing `\]` must each be on their own line.
  - A single-line `\[ ... \]` is only treated as a block when it is on its own line. Text before it on the same line is no longer dropped, as it was in 1.1.0, and two formulas on one line now render separately.
  - A block is only closed by the delimiter that opened it, so `$`, `$$` and `\[ ... \]` no longer close each other.
  - Display delimiters can be indented by up to 3 spaces. Lines indented by 4 or more spaces, or by a tab, are treated as Markdown code blocks. This includes single-line `\[ ... \]`, which 1.1.0 rendered as a formula.
  - Empty brackets no longer produce an empty formula, and a `\[` with no matching `\]` is left as ordinary text.

## 1.1.0

- Raised minimum supported versions to Flutter `>=3.35.0` and Dart `^3.9.0` (apps on older Flutter versions continue resolving `1.0.5`).
- Updated `flutter_markdown_plus` dependency to `^1.1.0`.
- Switched `lib/src/latex_element_builder.dart` from `material.dart` to `widgets.dart`.
- Updated the example app to the Flutter 3.50.1 template (Gradle KTS, Java 17, UIScene, and `flutter_bootstrap.js`).
- Replaced `golden_toolkit` with `flutter_test`'s `matchesGoldenFile`, adding tight-cropped goldens and TeX AST/widget assertions, and pinned the CI and publish workflows.

## 1.0.5

- Updated flutter_markdown_plus dependency to ^1.0.5

## 1.0.4

- Updated flutter_markdown_plus dependency to ^1.0.3

## 1.0.3

- Updated flutter_markdown_plus dependency

## 1.0.2

- Updated flutter_markdown_plus dependency

## 1.0.1

- Updated README.md.

## 1.0.0

- Changed to use the `flutter_markdown_plus` package for rendering LaTeX.

## 0.3.4

- Updated inline latex rules

## 0.3.3

- Fixed issue with BlockSyntax handling of PHP code

## 0.3.2

- Bump flutter_markdown from 0.6.23 to 0.7.1 dependencies

## 0.3.1

- Fixed issue with inline LaTeX not rendering properly in OpenAI responses.
- Addressed problem with long LaTeX expressions exceeding screen width.

## 0.3.0

- Added support for text scaling using the textScaleFactor.
- Resolved issue with inline Latex display appearing on a new line within long text.

## 0.2.0

- Support for block delimiters '[]' and inline delimiters '()' in the responses returned by OpenAI.

## 0.1.4

- Update flutter_markdown to 0.6.18+3

## 0.1.3

- Update flutter_math_fork to 0.7.2

## 0.1.2

- Add LaTeX text style supports.

## 0.1.1

- Update package description.
- Update readme.

## 0.1.0

- Initial release.
