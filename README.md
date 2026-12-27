# Flutter Markdown Plus LaTeX

[![pub version](https://img.shields.io/pub/v/flutter_markdown_plus_latex)](https://pub.dev/packages/flutter_markdown_plus_latex)
[![pub points](https://img.shields.io/pub/points/flutter_markdown_plus_latex)](https://pub.dev/packages/flutter_markdown_plus_latex/score)
[![CI](https://github.com/foresightmobile/flutter_markdown_plus_latex/actions/workflows/flutter.yaml/badge.svg?branch=main)](https://github.com/foresightmobile/flutter_markdown_plus_latex/actions/workflows/flutter.yaml)

Renders LaTeX formulas in Markdown displayed with [`flutter_markdown_plus`](https://pub.dev/packages/flutter_markdown_plus). The formulas are drawn by [`flutter_math_fork`](https://pub.dev/packages/flutter_math_fork).

## Install

```shell
flutter pub add flutter_markdown_plus flutter_markdown_plus_latex
```

The examples below also import [`markdown`](https://pub.dev/packages/markdown) directly, so add that too:

```shell
flutter pub add markdown
```

The [compatibility table](#compatibility) shows which Flutter version each release needs.

## Usage

### With GitHub Flavored Markdown

This setup renders tables, fenced code blocks, task lists and strikethrough as well as LaTeX:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_markdown_plus_latex/flutter_markdown_plus_latex.dart';
import 'package:markdown/markdown.dart' as md;

const markdownText = r'''
The area of a circle is ~~2πr~~ $\pi r^2$.

| Shape  | Area          |
| ------ | ------------- |
| Circle | $\pi r^2$     |
| Sphere | \(4 \pi r^2\) |
''';

class FormulaText extends StatelessWidget {
  const FormulaText({super.key});

  @override
  Widget build(BuildContext context) {
    return MarkdownBody(
      data: markdownText,
      builders: {
        'latex': LatexElementBuilder(),
      },
      extensionSet: md.ExtensionSet(
        [
          ...md.ExtensionSet.gitHubFlavored.blockSyntaxes,
          LatexBlockSyntax(),
        ],
        [
          ...md.ExtensionSet.gitHubFlavored.inlineSyntaxes,
          LatexInlineSyntax(),
        ],
      ),
    );
  }
}
```

`flutter_markdown_plus` uses `md.ExtensionSet.gitHubFlavored` by default, and any `extensionSet` you pass replaces it. If you pass only the two LaTeX syntaxes, tables and the other GitHub features stop rendering. Spreading the `gitHubFlavored` syntaxes into your own set keeps them.

### LaTeX and basic Markdown only

If you don't need the GitHub features, pass the LaTeX syntaxes on their own:

```dart
MarkdownBody(
  data: r'The hypotenuse is $c = \sqrt{a^2 + b^2}$.',
  builders: {
    'latex': LatexElementBuilder(),
  },
  extensionSet: md.ExtensionSet(
    [LatexBlockSyntax()],
    [LatexInlineSyntax()],
  ),
)
```

### Formula style

Pass a `textStyle` or `textScaleFactor` to `LatexElementBuilder` to change how formulas look:

```dart
LatexElementBuilder(
  textStyle: const TextStyle(color: Color(0xFF1565C0)),
  textScaleFactor: 1.2,
)
```

For inline formulas, `textScaleFactor` multiplies the text scale of the surrounding text. Display formulas use the value as given.

## Supported syntax

| Delimiters | Result |
| --- | --- |
| `$...$` or `\(...\)` | Inline formula, on the same line as the surrounding text |
| `$$...$$` or `\[...\]` | Display formula |
| `$$` or `\[` on its own line, closed by `$$` or `\]` on its own line | Display formula that can span several lines |

Use the multiline form for environments such as `aligned`:

```text
\[
\begin{aligned}
(a + b)^2 &= (a + b)(a + b) \\
          &= a^2 + 2ab + b^2
\end{aligned}
\]
```

- When a formula is written on one line, its closing delimiter must be followed by a space, the end of the line, or one of `?`, `!`, `.`, `,` and `:`.
- `( ... )` and `[ ... ]` with a space inside each bracket are also treated as formulas, inline and display respectively.
- Delimiters on their own line can be indented by up to three spaces. Markdown treats lines indented by four or more as code.
- Formulas wider than the available space scroll horizontally.
- In Dart code, put the Markdown in a raw string (`r'...'`) so you don't have to escape `$` and `\`.

## Rendering sample

```text
This is inline latex: $f(x) = \sum_{i=0}^{n} \frac{a_i}{1+x}$

This is block level latex:

$$
c = \pm\sqrt{a^2 + b^2}
$$

This is inline latex with displayMode: $$f(x) = \sum_{i=0}^{n} \frac{a_i}{1+x}$$

The relationship between the height and the side length of an equilateral triangle is:

\[ \text{Height} = \frac{\sqrt{3}}{2} \times \text{Side Length} \]

\[ \text{X} = \frac{1}{2} \times \text{Y} \times \text{Z} = \frac{1}{2} \times 9 \times \frac{\sqrt{3}}{2} \times 9 = \frac{81\sqrt{3}}{4} \]

The basic form of the Taylor series is:

\[f(x) = f(a) + f'(a)(x-a) + \frac{f''(a)}{2!}(x-a)^2 + \frac{f'''(a)}{3!}(x-a)^3 + \cdots\]

where \(f(x)\) is the function to be expanded, \(a\) is the expansion point, \(f'(a)\), \(f''(a)\), \(f'''(a)\), etc., are the first, second, third, and so on derivatives of the function at point \(a\), and \(n!\) denotes the factorial of \(n\).

In particular, when \(a=0\), this expansion is called the Maclaurin series.
```

![Inline and display LaTeX formulas rendered inside Markdown text](https://raw.githubusercontent.com/foresightmobile/flutter_markdown_plus_latex/main/doc/img/demo.jpg)

The [example app](https://github.com/foresightmobile/flutter_markdown_plus_latex/tree/main/example) displays a similar document.

## Compatibility

| `flutter_markdown_plus_latex` | `flutter_markdown_plus` | Flutter |
| --- | --- | --- |
| `1.2.1`, `1.2.2` | `>=1.1.0 <3.0.0` | `>=3.35.0` (`flutter_markdown_plus` 2.x needs `>=3.47.0`) |
| `1.1.0`, `1.2.0` | `^1.1.0` | `>=3.35.0` |
| `1.0.5` | `^1.0.5` | `>=3.27.1`, for apps on Flutter versions before 3.35.0 |

`flutter pub get` picks versions that support your Flutter version.

## Maintainers and credits

Maintained by [Foresight Mobile](https://foresightmobile.com/): [Gareth Reese](https://github.com/gazreese) and [Marko Radisavljevic](https://github.com/Prototypev1).

Forked from [`flutter_markdown_latex`](https://pub.dev/packages/flutter_markdown_latex), built for [`flutter_markdown_plus`](https://pub.dev/packages/flutter_markdown_plus).
