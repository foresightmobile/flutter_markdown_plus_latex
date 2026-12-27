import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_markdown_plus_latex/flutter_markdown_plus_latex.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;

List<md.Node> _parseMarkdown(
  String data, {
  md.ExtensionSet? extensionSet,
  List<md.BlockSyntax>? blockSyntaxes,
  List<md.InlineSyntax>? inlineSyntaxes,
}) {
  final md.Document document = md.Document(
    blockSyntaxes: blockSyntaxes,
    inlineSyntaxes: inlineSyntaxes,
    extensionSet:
        extensionSet ??
        md.ExtensionSet([LatexBlockSyntax()], [LatexInlineSyntax()]),
    encodeHtml: false,
  );
  return document.parseLines(const LineSplitter().convert(data));
}

List<md.Element> _findElementsByTag(List<md.Node> nodes, String tag) {
  final List<md.Element> matches = <md.Element>[];
  void visit(md.Node node) {
    if (node is md.Element) {
      if (node.tag == tag) {
        matches.add(node);
      }
      final List<md.Node>? children = node.children;
      if (children != null) {
        for (final md.Node child in children) {
          visit(child);
        }
      }
    }
  }

  for (final md.Node node in nodes) {
    visit(node);
  }
  return matches;
}

Widget _buildMarkdownApp(String markdown) {
  return MaterialApp(
    home: Scaffold(
      body: MarkdownBody(
        selectable: true,
        data: markdown,
        builders: {'latex': LatexElementBuilder()},
        extensionSet: md.ExtensionSet(
          [LatexBlockSyntax()],
          [LatexInlineSyntax()],
        ),
      ),
    ),
  );
}

List<String> _renderedSelectableTexts(WidgetTester tester) {
  return tester
      .widgetList<SelectableText>(find.byType(SelectableText))
      .map((SelectableText w) => w.textSpan?.toPlainText() ?? w.data ?? '')
      .toList();
}

void main() {
  group('LatexBlockSyntax AST unit tests', () {
    test('parses single-line bracket block as display latex', () {
      final List<md.Node> nodes = _parseMarkdown(r'\[ x^2 + y^2 = z^2 \]');
      final List<md.Element> latexNodes = _findElementsByTag(nodes, 'latex');

      expect(latexNodes, hasLength(1));
      expect(latexNodes.single.attributes['MathStyle'], 'display');
      expect(latexNodes.single.textContent, r'x^2 + y^2 = z^2');
    });

    test('parses multiline bracket aligned block (issue #11)', () {
      const String markdown = r'''
\[
\begin{aligned}
\text{Class A front-end} &= 0.025 \times 50{,}000 = 1{,}250 \\
\text{Class A 12b-1 (4 yrs)} &= 0.0025 \times 50{,}000 \times 4 = 500 \\
\text{Class A total} &= 1{,}250 + 500 = 1{,}750 \\
\text{Class C 12b-1 (4 yrs)} &= 0.01 \times 50{,}000 \times 4 = 2{,}000
\end{aligned}
\]
''';
      final List<md.Node> nodes = _parseMarkdown(markdown);
      final List<md.Element> latexNodes = _findElementsByTag(nodes, 'latex');

      expect(latexNodes, hasLength(1));
      expect(latexNodes.single.attributes['MathStyle'], 'display');
      expect(latexNodes.single.textContent, r'''
\begin{aligned}
\text{Class A front-end} &= 0.025 \times 50{,}000 = 1{,}250 \\
\text{Class A 12b-1 (4 yrs)} &= 0.0025 \times 50{,}000 \times 4 = 500 \\
\text{Class A total} &= 1{,}250 + 500 = 1{,}750 \\
\text{Class C 12b-1 (4 yrs)} &= 0.01 \times 50{,}000 \times 4 = 2{,}000
\end{aligned}''');
    });

    test('allows up to 3 leading spaces and blank/indented inner lines', () {
      const String markdown =
          '   \\[\n'
          '    a = 1\n'
          '\n'
          '    b = 2\n'
          '   \\]   ';
      final List<md.Node> nodes = _parseMarkdown(markdown);
      final List<md.Element> latexNodes = _findElementsByTag(nodes, 'latex');

      expect(latexNodes, hasLength(1));
      expect(latexNodes.single.attributes['MathStyle'], 'display');
      expect(latexNodes.single.textContent, 'a = 1\n\n    b = 2');
    });

    test('does not hijack 4+ space or tab indented code blocks as latex', () {
      const List<String> indentedCases = <String>[
        '    \\[ x^2 + y^2 = z^2 \\]',
        '    \\[\n    x = 1\n    \\]',
        '\t\\[ x = 1 \\]',
        '\t\\[\n\tx = 1\n\t\\]',
        '    \$\$\n    x = 1\n    \$\$',
        '    \$\n    x = 1\n    \$',
      ];

      for (final String markdown in indentedCases) {
        final List<md.Node> nodes = _parseMarkdown(markdown);
        expect(
          _findElementsByTag(nodes, 'latex'),
          isEmpty,
          reason: 'Indented code block was hijacked: $markdown',
        );
        expect(
          _findElementsByTag(nodes, 'code'),
          hasLength(1),
          reason: 'Expected code element for: $markdown',
        );
      }
    });

    test('preserves fenced code blocks containing bracket formulas', () {
      const String markdown = '''
```latex
\\[
x = 1
\\]
```
''';
      final List<md.Node> nodes = _parseMarkdown(
        markdown,
        extensionSet: md.ExtensionSet.gitHubFlavored,
        blockSyntaxes: [LatexBlockSyntax()],
        inlineSyntaxes: [LatexInlineSyntax()],
      );

      expect(_findElementsByTag(nodes, 'latex'), isEmpty);
      final List<md.Element> codeNodes = _findElementsByTag(nodes, 'code');
      expect(codeNodes, hasLength(1));
      expect(codeNodes.single.textContent, '\\[\nx = 1\n\\]\n');
    });

    test('does not match empty or whitespace-only brackets as block latex', () {
      const List<String> emptyCases = <String>[
        r'\[\]',
        r'\[   \]',
        '\\[\n\\]',
        '\\[\n   \n\t\n\\]',
      ];

      for (final String markdown in emptyCases) {
        final List<md.Node> nodes = _parseMarkdown(
          markdown,
          extensionSet: md.ExtensionSet([LatexBlockSyntax()], const []),
        );
        expect(
          _findElementsByTag(nodes, 'latex'),
          isEmpty,
          reason: 'Empty bracket block should not produce latex AST: $markdown',
        );
      }
    });

    test('does not swallow rest of document on unclosed \\[', () {
      const String markdown = r'''
\[
x = 1

Regular paragraph with **bold** text.
''';
      final List<md.Node> nodes = _parseMarkdown(markdown);

      expect(_findElementsByTag(nodes, 'latex'), isEmpty);
      expect(_findElementsByTag(nodes, 'strong'), hasLength(1));
      expect(_findElementsByTag(nodes, 'p'), hasLength(2));
    });

    test(
      'unclosed \\[ does not swallow subsequent valid \\[ ... \\] block',
      () {
        const String markdown = r'''
First unclosed:
\[
some prose

Second valid:
\[
y = 2
\]
''';
        final List<md.Node> nodes = _parseMarkdown(markdown);
        final List<md.Element> latexNodes = _findElementsByTag(nodes, 'latex');

        expect(latexNodes, hasLength(1));
        expect(latexNodes.single.textContent, 'y = 2');
        final List<md.Element> paragraphs = _findElementsByTag(nodes, 'p');
        expect(
          paragraphs.map((md.Element p) => p.textContent).toList(),
          containsAll(<String>[
            'First unclosed:\n[\nsome prose',
            'Second valid:',
          ]),
        );
      },
    );

    test(
      'handles pathological unclosed bracket input without catastrophic backtracking',
      () {
        final String manyBackslashes = '\\[${'\\' * 20000}';
        final String manyLines =
            '\\[\n${List<String>.filled(1000, 'x = 1').join('\n')}';

        final Stopwatch sw = Stopwatch()..start();
        final List<md.Node> nodes1 = _parseMarkdown(manyBackslashes);
        final List<md.Node> nodes2 = _parseMarkdown(manyLines);
        sw.stop();

        expect(_findElementsByTag(nodes1, 'latex'), isEmpty);
        expect(_findElementsByTag(nodes2, 'latex'), isEmpty);
        expect(sw.elapsedMilliseconds, lessThan(2000));
      },
    );

    test('handles nested square brackets inside \\[ ... \\]', () {
      final List<md.Node> singleNodes = _parseMarkdown(r'\[ \sqrt[3]{x} \]');
      final List<md.Element> singleLatex = _findElementsByTag(
        singleNodes,
        'latex',
      );
      expect(singleLatex, hasLength(1));
      expect(singleLatex.single.textContent, r'\sqrt[3]{x}');

      final List<md.Node> multiNodes = _parseMarkdown('\\[\n\\sqrt[3]{x}\n\\]');
      final List<md.Element> multiLatex = _findElementsByTag(
        multiNodes,
        'latex',
      );
      expect(multiLatex, hasLength(1));
      expect(multiLatex.single.textContent, r'\sqrt[3]{x}');
    });

    test(
      'does not greedily merge multiple \\[ ... \\] expressions on one line',
      () {
        final List<md.Node> nodes = _parseMarkdown(r'\[ a \] and \[ b \]');
        final List<md.Element> latexNodes = _findElementsByTag(nodes, 'latex');

        expect(latexNodes, hasLength(2));
        expect(latexNodes[0].attributes['MathStyle'], 'display');
        expect(latexNodes[0].textContent.trim(), 'a');
        expect(latexNodes[1].attributes['MathStyle'], 'display');
        expect(latexNodes[1].textContent.trim(), 'b');
      },
    );

    test('does not cross-close mismatched \$, \$\$, and \\[ delimiters', () {
      const String dollarWithBracket = '''
\$\$
\$
\\[ x \\]
x = 1
\$\$
''';
      final List<md.Element> dollarLatex = _findElementsByTag(
        _parseMarkdown(dollarWithBracket),
        'latex',
      );
      expect(dollarLatex, hasLength(1));
      expect(dollarLatex.single.textContent, '\$\n\\[ x \\]\nx = 1');

      const String bracketWithDollars = '''
\\[
\$\$
\$
x = 1
\\]
''';
      final List<md.Element> bracketLatex = _findElementsByTag(
        _parseMarkdown(bracketWithDollars),
        'latex',
      );
      expect(bracketLatex, hasLength(1));
      expect(bracketLatex.single.textContent, '\$\$\n\$\nx = 1');
    });

    test('interrupts preceding paragraph only when \\[ ... \\] is closed', () {
      final List<md.Node> closedNodes = _parseMarkdown(
        'Formula:\n\\[\nx = 1\n\\]',
      );
      expect(_findElementsByTag(closedNodes, 'latex'), hasLength(1));
      expect(_findElementsByTag(closedNodes, 'p'), hasLength(2));

      final List<md.Node> unclosedNodes = _parseMarkdown(
        'Formula:\n\\[\nx = 1',
      );
      expect(_findElementsByTag(unclosedNodes, 'latex'), isEmpty);
      expect(_findElementsByTag(unclosedNodes, 'p'), hasLength(1));
    });
  });

  group('Multiline bracket widget & TeX AST tests', () {
    testWidgets(
      'renders multiline \\begin{aligned} block with exact TeX AST (issue #11)',
      (tester) async {
        const String expectedTex = r'''
\begin{aligned}
\text{Class A front-end} &= 0.025 \times 50{,}000 = 1{,}250 \\
\text{Class A 12b-1 (4 yrs)} &= 0.0025 \times 50{,}000 \times 4 = 500 \\
\text{Class A total} &= 1{,}250 + 500 = 1{,}750 \\
\text{Class C 12b-1 (4 yrs)} &= 0.01 \times 50{,}000 \times 4 = 2{,}000
\end{aligned}''';

        const String markdown =
            '''
OpenAI block latex (multiline brackets):

\\[
$expectedTex
\\]
''';

        await tester.pumpWidget(_buildMarkdownApp(markdown));

        final List<Math> mathWidgets = tester
            .widgetList<Math>(find.byType(Math))
            .toList();
        expect(mathWidgets, hasLength(1));
        expect(mathWidgets.single.mathStyle, MathStyle.display);
        expect(mathWidgets.single.parseError, isNull);
        expect(
          mathWidgets.single.ast!.greenRoot.toJson().toString(),
          equals(Math.tex(expectedTex).ast!.greenRoot.toJson().toString()),
        );
        expect(
          _renderedSelectableTexts(tester),
          equals(<String>['OpenAI block latex (multiline brackets):']),
        );
      },
    );

    testWidgets(
      'renders multiline bracket block with leading spaces and inner blank/indented lines',
      (tester) async {
        const String expectedTex = 'a = 1\n\n    b = 2';
        const String markdown =
            '   \\[\n'
            '    a = 1\n'
            '\n'
            '    b = 2\n'
            '   \\]';

        await tester.pumpWidget(_buildMarkdownApp(markdown));

        final List<Math> mathWidgets = tester
            .widgetList<Math>(find.byType(Math))
            .toList();
        expect(mathWidgets, hasLength(1));
        expect(mathWidgets.single.mathStyle, MathStyle.display);
        expect(mathWidgets.single.parseError, isNull);
        expect(
          mathWidgets.single.ast!.greenRoot.toJson().toString(),
          equals(Math.tex(expectedTex).ast!.greenRoot.toJson().toString()),
        );
      },
    );

    testWidgets(
      'renders single-line bracket block with up to 3 leading spaces',
      (tester) async {
        await tester.pumpWidget(
          _buildMarkdownApp(r'   \[ x^2 + y^2 = z^2 \]   '),
        );

        final List<Math> mathWidgets = tester
            .widgetList<Math>(find.byType(Math))
            .toList();
        expect(mathWidgets, hasLength(1));
        expect(mathWidgets.single.mathStyle, MathStyle.display);
        expect(mathWidgets.single.parseError, isNull);
        expect(
          mathWidgets.single.ast!.greenRoot.toJson().toString(),
          equals(
            Math.tex(r'x^2 + y^2 = z^2').ast!.greenRoot.toJson().toString(),
          ),
        );
      },
    );

    testWidgets('4-space indented code block does not render Math widget', (
      tester,
    ) async {
      await tester.pumpWidget(_buildMarkdownApp('    \\[\n    x = 1\n    \\]'));

      expect(find.byType(Math), findsNothing);
      expect(_renderedSelectableTexts(tester), isNotEmpty);
    });

    testWidgets('empty bracket blocks do not crash or produce Math widgets', (
      tester,
    ) async {
      const List<String> emptyCases = <String>[
        r'\[\]',
        r'\[   \]',
        '\\[\n\\]',
        '\\[\n   \n\t\n\\]',
      ];

      for (final String markdown in emptyCases) {
        await tester.pumpWidget(_buildMarkdownApp(markdown));
        expect(
          find.byType(Math),
          findsNothing,
          reason: 'Empty bracket input should not render Math: $markdown',
        );
      }
    });

    testWidgets(
      'unclosed \\[ leaves following paragraph and valid block intact',
      (tester) async {
        const String markdown = r'''
\[
unclosed prose

Following **bold** paragraph.

\[
y = 2
\]
''';
        await tester.pumpWidget(_buildMarkdownApp(markdown));

        final List<Math> mathWidgets = tester
            .widgetList<Math>(find.byType(Math))
            .toList();
        expect(mathWidgets, hasLength(1));
        expect(mathWidgets.single.mathStyle, MathStyle.display);
        expect(mathWidgets.single.parseError, isNull);
        expect(
          mathWidgets.single.ast!.greenRoot.toJson().toString(),
          equals(Math.tex('y = 2').ast!.greenRoot.toJson().toString()),
        );
        expect(
          _renderedSelectableTexts(tester),
          contains('Following bold paragraph.'),
        );
      },
    );

    testWidgets(
      'renders multiple \\[ ... \\] expressions on one line separately',
      (tester) async {
        await tester.pumpWidget(_buildMarkdownApp(r'\[ a \] and \[ b \]'));

        final List<Math> mathWidgets = tester
            .widgetList<Math>(find.byType(Math))
            .toList();
        expect(mathWidgets, hasLength(2));
        expect(mathWidgets[0].mathStyle, MathStyle.display);
        expect(mathWidgets[1].mathStyle, MathStyle.display);
        expect(
          mathWidgets
              .map((Math m) => m.ast!.greenRoot.toJson().toString())
              .toList(),
          equals(<String>[
            Math.tex(' a ').ast!.greenRoot.toJson().toString(),
            Math.tex(' b ').ast!.greenRoot.toJson().toString(),
          ]),
        );
        expect(_renderedSelectableTexts(tester).join(), contains(' and '));
      },
    );
  });
}
