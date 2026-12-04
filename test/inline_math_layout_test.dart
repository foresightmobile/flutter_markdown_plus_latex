import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_markdown_plus_latex/flutter_markdown_plus_latex.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;

import 'golden_diff_comparator.dart';

const _goldensEnabled = bool.fromEnvironment('GOLDENS');

Future<void> _loadMathFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  const packagePath = 'packages/flutter_math_fork/';
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final assets = (entry['fonts'] as List)
        .cast<Map<String, dynamic>>()
        .map((font) => font['asset'] as String)
        .where((asset) => asset.startsWith(packagePath))
        .toList();
    if (assets.isEmpty) continue;

    final family = entry['family'] as String;
    final loader = FontLoader(
      family.startsWith(packagePath) ? family : '$packagePath$family',
    );
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }
}

Widget _buildMarkdownTestApp({
  required String data,
  Key? markdownKey,
  bool selectable = false,
  double width = 360,
  Key? previewKey,
  TextScaler? textScaler,
  double? latexTextScaleFactor,
  md.ExtensionSet? extensionSet,
  TableColumnWidth? tableColumnWidth,
  Widget Function(Widget child)? wrapBody,
}) {
  Widget markdown = MarkdownBody(
    key: markdownKey,
    selectable: selectable,
    data: data,
    builders: {
      'latex': LatexElementBuilder(textScaleFactor: latexTextScaleFactor),
    },
    extensionSet:
        extensionSet ??
        md.ExtensionSet([LatexBlockSyntax()], [LatexInlineSyntax()]),
    styleSheet: MarkdownStyleSheet(
      p: const TextStyle(fontSize: 16, fontFamily: 'Ahem'),
      tableColumnWidth: tableColumnWidth,
    ),
  );
  if (wrapBody != null) {
    markdown = wrapBody(markdown);
  }
  return MaterialApp(
    builder: textScaler == null
        ? null
        : (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          ),
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: RepaintBoundary(
          key: previewKey,
          child: ColoredBox(
            color: Colors.white,
            child: SizedBox(
              width: width,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: markdown,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (_goldensEnabled) {
      final GoldenFileComparator current = goldenFileComparator;
      if (current is LocalFileComparator) {
        goldenFileComparator = GoldenDiffComparator(
          Uri.parse('${current.basedir}test.dart'),
          tolerance: 0.001,
        );
      }
    }
    await _loadMathFonts();
  });

  testWidgets('inline math stays on the same line as surrounding text', (
    tester,
  ) async {
    const preview = ValueKey<String>('inline math preview');
    const prefix = 'Before ';
    const suffix = ' after.';
    const paragraphText = '$prefix\uFFFC$suffix';

    await tester.pumpWidget(
      _buildMarkdownTestApp(data: r'Before $x^2$ after.', previewKey: preview),
    );

    final math = find.byType(Math);
    expect(math, findsOneWidget);
    expect(tester.widget<Math>(math).mathStyle, MathStyle.text);

    final paragraph = find.byWidgetPredicate(
      (widget) =>
          widget is RichText && widget.text.toPlainText() == paragraphText,
    );
    expect(paragraph, findsOneWidget);

    final renderParagraph = tester.renderObject<RenderParagraph>(paragraph);
    final before = renderParagraph
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 6),
        )
        .single;
    final after = renderParagraph
        .getBoxesForSelection(
          const TextSelection(
            baseOffset: prefix.length + 2,
            extentOffset: paragraphText.length,
          ),
        )
        .single;
    expect(after.top, closeTo(before.top, 0.01));

    final mathCenter = renderParagraph.globalToLocal(tester.getCenter(math));
    expect(mathCenter.dx, inInclusiveRange(before.right, after.left));
    expect(mathCenter.dy, inInclusiveRange(before.top, before.bottom));

    if (_goldensEnabled) {
      await expectLater(
        find.byKey(preview),
        matchesGoldenFile('goldens/inline_math_same_line.png'),
      );
    }
  });

  testWidgets('inline math stays merged when MarkdownBody is selectable', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildMarkdownTestApp(data: r'Before $x^2$ after.', selectable: true),
    );

    final math = find.byType(Math);
    expect(math, findsOneWidget);
    expect(tester.widget<Math>(math).mathStyle, MathStyle.text);

    final selectable = find.byType(SelectableText);
    expect(selectable, findsOneWidget);
    final widget = tester.widget<SelectableText>(selectable);
    expect(widget.textSpan?.toPlainText(), 'Before \uFFFC after.');

    final selectableRect = tester.getRect(selectable);
    final mathCenter = tester.getCenter(math);
    expect(
      mathCenter.dy,
      inInclusiveRange(selectableRect.top, selectableRect.bottom),
    );
  });

  testWidgets(
    'multiple inline formulas in one paragraph stay on the same line',
    (tester) async {
      const paragraphText = 'First \uFFFC middle \uFFFC end.';

      await tester.pumpWidget(
        _buildMarkdownTestApp(
          width: 480,
          data: r'First $a^2$ middle $b^2$ end.',
        ),
      );

      final maths = find.byType(Math);
      expect(maths, findsNWidgets(2));
      for (final mathWidget in tester.widgetList<Math>(maths)) {
        expect(mathWidget.mathStyle, MathStyle.text);
      }

      final paragraph = find.byWidgetPredicate(
        (widget) =>
            widget is RichText && widget.text.toPlainText() == paragraphText,
      );
      expect(paragraph, findsOneWidget);

      final renderParagraph = tester.renderObject<RenderParagraph>(paragraph);
      final first = renderParagraph
          .getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 5),
          )
          .single;
      final middleStart = paragraphText.indexOf('middle');
      final middle = renderParagraph
          .getBoxesForSelection(
            TextSelection(
              baseOffset: middleStart,
              extentOffset: middleStart + 'middle'.length,
            ),
          )
          .single;
      final endStart = paragraphText.indexOf('end.');
      final end = renderParagraph
          .getBoxesForSelection(
            TextSelection(
              baseOffset: endStart,
              extentOffset: paragraphText.length,
            ),
          )
          .single;

      expect(middle.top, closeTo(first.top, 0.01));
      expect(end.top, closeTo(first.top, 0.01));

      final math0Center = renderParagraph.globalToLocal(
        tester.getCenter(maths.at(0)),
      );
      final math1Center = renderParagraph.globalToLocal(
        tester.getCenter(maths.at(1)),
      );
      expect(math0Center.dx, inInclusiveRange(first.right, middle.left));
      expect(math1Center.dx, inInclusiveRange(middle.right, end.left));
      expect(math0Center.dy, inInclusiveRange(first.top, first.bottom));
      expect(math1Center.dy, inInclusiveRange(first.top, first.bottom));
    },
  );

  testWidgets('punctuation after inline math stays on the same line', (
    tester,
  ) async {
    const paragraphText = 'Value \uFFFC, and \uFFFC!';

    await tester.pumpWidget(
      _buildMarkdownTestApp(data: r'Value $x$, and $y$!'),
    );

    final maths = find.byType(Math);
    expect(maths, findsNWidgets(2));

    final paragraph = find.byWidgetPredicate(
      (widget) =>
          widget is RichText && widget.text.toPlainText() == paragraphText,
    );
    expect(paragraph, findsOneWidget);

    final renderParagraph = tester.renderObject<RenderParagraph>(paragraph);
    final valueBox = renderParagraph
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 5),
        )
        .single;
    final commaIndex = paragraphText.indexOf(',');
    final commaBox = renderParagraph
        .getBoxesForSelection(
          TextSelection(baseOffset: commaIndex, extentOffset: commaIndex + 1),
        )
        .single;
    final bangIndex = paragraphText.indexOf('!');
    final bangBox = renderParagraph
        .getBoxesForSelection(
          TextSelection(baseOffset: bangIndex, extentOffset: bangIndex + 1),
        )
        .single;

    expect(commaBox.top, closeTo(valueBox.top, 0.01));
    expect(bangBox.top, closeTo(valueBox.top, 0.01));

    final math0Center = renderParagraph.globalToLocal(
      tester.getCenter(maths.at(0)),
    );
    final math1Center = renderParagraph.globalToLocal(
      tester.getCenter(maths.at(1)),
    );
    expect(math0Center.dx, inInclusiveRange(valueBox.right, commaBox.left));
    expect(math1Center.dx, inInclusiveRange(commaBox.right, bangBox.left));
  });

  testWidgets(
    'OpenAI inline syntax stays on the same line as surrounding text',
    (tester) async {
      const paragraphText = 'Value \uFFFC here.';

      await tester.pumpWidget(
        _buildMarkdownTestApp(data: r'Value \(x^2\) here.'),
      );

      final math = find.byType(Math);
      expect(math, findsOneWidget);
      expect(tester.widget<Math>(math).mathStyle, MathStyle.text);

      final paragraph = find.byWidgetPredicate(
        (widget) =>
            widget is RichText && widget.text.toPlainText() == paragraphText,
      );
      expect(paragraph, findsOneWidget);

      final renderParagraph = tester.renderObject<RenderParagraph>(paragraph);
      final before = renderParagraph
          .getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 5),
          )
          .single;
      final afterStart = paragraphText.indexOf('here.');
      final after = renderParagraph
          .getBoxesForSelection(
            TextSelection(
              baseOffset: afterStart,
              extentOffset: paragraphText.length,
            ),
          )
          .single;

      expect(after.top, closeTo(before.top, 0.01));
      final mathCenter = renderParagraph.globalToLocal(tester.getCenter(math));
      expect(mathCenter.dx, inInclusiveRange(before.right, after.left));
    },
  );

  testWidgets('display math remains block-level and horizontally scrollable', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildMarkdownTestApp(
        width: 140,
        data: '''
Before

\$\$
a + b + c + d + e + f + g + h + i + j + k + l = m
\$\$

After
''',
      ),
    );

    expect(tester.takeException(), isNull);

    final math = find.byType(Math);
    expect(math, findsOneWidget);
    expect(tester.widget<Math>(math).mathStyle, MathStyle.display);

    final scroller = find.ancestor(
      of: math,
      matching: find.byType(SingleChildScrollView),
    );
    expect(scroller, findsOneWidget);
    expect(
      tester.widget<SingleChildScrollView>(scroller).scrollDirection,
      Axis.horizontal,
    );

    final scrollable = find.descendant(
      of: scroller,
      matching: find.byType(Scrollable),
    );
    final scrollableState = tester.state<ScrollableState>(scrollable);
    expect(scrollableState.position.maxScrollExtent, greaterThan(0));

    final before = find.text('Before');
    final after = find.text('After');
    expect(before, findsOneWidget);
    expect(after, findsOneWidget);

    final beforeRect = tester.getRect(before);
    final scrollerRect = tester.getRect(scroller);
    final afterRect = tester.getRect(after);
    expect(beforeRect.bottom, lessThanOrEqualTo(scrollerRect.top));
    expect(scrollerRect.bottom, lessThanOrEqualTo(afterRect.top));
  });

  testWidgets(
    'inline math parse error renders fallback inline without breaking text',
    (tester) async {
      const paragraphText = 'Before \uFFFC after.';

      await tester.pumpWidget(
        _buildMarkdownTestApp(data: r'Before $\frac{1}$ after.'),
      );

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Parser Error:'), findsOneWidget);

      final math = find.byType(Math);
      expect(math, findsOneWidget);
      final mathWidget = tester.widget<Math>(math);
      expect(mathWidget.mathStyle, MathStyle.text);
      expect(mathWidget.parseError, isNotNull);

      final paragraph = find.byWidgetPredicate(
        (widget) =>
            widget is RichText && widget.text.toPlainText() == paragraphText,
      );
      expect(paragraph, findsOneWidget);
    },
  );

  testWidgets('LatexElementBuilder returns SizedBox for empty text', (
    tester,
  ) async {
    late Widget built;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (context) {
            built = LatexElementBuilder().visitElementAfterWithContext(
              context,
              md.Element.text('latex', ''),
              null,
              null,
            );
            return built;
          },
        ),
      ),
    );

    expect(built, isA<SizedBox>());
  });

  testWidgets('inline math scales once under system TextScaler.linear(2.0)', (
    tester,
  ) async {
    for (final selectable in [false, true]) {
      await tester.pumpWidget(
        _buildMarkdownTestApp(
          markdownKey: UniqueKey(),
          width: 480,
          selectable: selectable,
          data: r'Before $x+y$ after.',
          textScaler: TextScaler.noScaling,
        ),
      );
      final baseSize = tester.getRect(find.byType(Math)).size;

      await tester.pumpWidget(
        _buildMarkdownTestApp(
          markdownKey: UniqueKey(),
          width: 480,
          selectable: selectable,
          data: r'Before $x+y$ after.',
          textScaler: const TextScaler.linear(2.0),
        ),
      );
      final scaledSize = tester.getRect(find.byType(Math)).size;

      expect(
        scaledSize.width / baseSize.width,
        closeTo(2.0, 0.05),
        reason: 'selectable=$selectable width must scale 2x, not 4x',
      );
      expect(
        scaledSize.height / baseSize.height,
        closeTo(2.0, 0.05),
        reason: 'selectable=$selectable height must scale 2x, not 4x',
      );
    }
  });

  testWidgets(
    'explicit textScaleFactor multiplies ambient TextScaler for inline math',
    (tester) async {
      await tester.pumpWidget(
        _buildMarkdownTestApp(
          markdownKey: UniqueKey(),
          width: 480,
          data: r'Before $x+y$ after.',
          textScaler: TextScaler.noScaling,
        ),
      );
      final baseSize = tester.getRect(find.byType(Math)).size;

      await tester.pumpWidget(
        _buildMarkdownTestApp(
          markdownKey: UniqueKey(),
          width: 480,
          data: r'Before $x+y$ after.',
          textScaler: TextScaler.noScaling,
          latexTextScaleFactor: 1.2,
        ),
      );
      final explicitAt1x = tester.getRect(find.byType(Math)).size;
      expect(explicitAt1x.width / baseSize.width, closeTo(1.2, 0.05));
      expect(explicitAt1x.height / baseSize.height, closeTo(1.2, 0.05));

      await tester.pumpWidget(
        _buildMarkdownTestApp(
          markdownKey: UniqueKey(),
          width: 480,
          data: r'Before $x+y$ after.',
          textScaler: const TextScaler.linear(2.0),
          latexTextScaleFactor: 1.2,
        ),
      );
      final explicitAt2x = tester.getRect(find.byType(Math)).size;
      expect(explicitAt2x.width / baseSize.width, closeTo(2.4, 0.1));
      expect(explicitAt2x.height / baseSize.height, closeTo(2.4, 0.1));
    },
  );

  testWidgets(
    'wide inline math scrolls horizontally without overflowing in narrow column',
    (tester) async {
      await tester.pumpWidget(
        _buildMarkdownTestApp(
          width: 160,
          data:
              r'Before $a+b+c+d+e+f+g+h+i+j+k+l+m+n+o+p+q+r+s+t+u+v+w$ after.',
        ),
      );

      expect(tester.takeException(), isNull);

      final math = find.byType(Math);
      expect(math, findsOneWidget);
      expect(tester.widget<Math>(math).mathStyle, MathStyle.text);

      final scroller = find.ancestor(
        of: math,
        matching: find.byType(SingleChildScrollView),
      );
      expect(scroller, findsOneWidget);
      expect(
        tester.widget<SingleChildScrollView>(scroller).scrollDirection,
        Axis.horizontal,
      );

      final scrollable = find.descendant(
        of: scroller,
        matching: find.byType(Scrollable),
      );
      final scrollableState = tester.state<ScrollableState>(scrollable);
      expect(scrollableState.position.maxScrollExtent, greaterThan(0));

      await tester.drag(scroller, const Offset(-80, 0));
      await tester.pump();
      expect(scrollableState.position.pixels, greaterThan(0));
    },
  );

  testWidgets('inline math works inside tables (intrinsic and flex columns)', (
    tester,
  ) async {
    final gfmWithLatex = md.ExtensionSet(
      [LatexBlockSyntax(), ...md.ExtensionSet.gitHubFlavored.blockSyntaxes],
      [LatexInlineSyntax(), ...md.ExtensionSet.gitHubFlavored.inlineSyntaxes],
    );
    const tableMarkdown = '''
| Label | Formula |
| --- | --- |
| Sum | Text \$x+y\$ end |
| Pyth | \$a^2 + b^2 = c^2\$ |
''';

    for (final columnWidth in const <TableColumnWidth>[
      IntrinsicColumnWidth(),
      FlexColumnWidth(),
    ]) {
      await tester.pumpWidget(
        _buildMarkdownTestApp(
          width: 400,
          data: tableMarkdown,
          extensionSet: gfmWithLatex,
          tableColumnWidth: columnWidth,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(Table), findsOneWidget);
      expect(find.byType(Math), findsNWidgets(2));
    }
  });

  testWidgets('inline math works inside IntrinsicWidth and IntrinsicHeight', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildMarkdownTestApp(
        width: 400,
        data: r'Inline $x^2 + y$ math.',
        wrapBody: (child) =>
            IntrinsicWidth(child: IntrinsicHeight(child: child)),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(Math), findsOneWidget);
  });

  testWidgets(
    'inline math parse error scales once under system TextScaler.linear(2.0)',
    (tester) async {
      for (final selectable in [false, true]) {
        await tester.pumpWidget(
          _buildMarkdownTestApp(
            markdownKey: UniqueKey(),
            width: 360,
            selectable: selectable,
            data: r'A $\invalid{$ b.',
            textScaler: TextScaler.noScaling,
          ),
        );
        expect(tester.widget<Math>(find.byType(Math)).parseError, isNotNull);
        final baseSize = tester.getRect(find.byType(Math)).size;

        await tester.pumpWidget(
          _buildMarkdownTestApp(
            markdownKey: UniqueKey(),
            width: 360,
            selectable: selectable,
            data: r'A $\invalid{$ b.',
            textScaler: const TextScaler.linear(2.0),
          ),
        );
        expect(tester.widget<Math>(find.byType(Math)).parseError, isNotNull);
        final scaledSize = tester.getRect(find.byType(Math)).size;

        expect(
          scaledSize.width / baseSize.width,
          closeTo(2.0, 0.1),
          reason: 'selectable=$selectable error width must scale 2x, not 4x',
        );
        expect(
          scaledSize.height / baseSize.height,
          closeTo(2.0, 0.1),
          reason: 'selectable=$selectable error height must scale 2x, not 4x',
        );
      }
    },
  );
}
