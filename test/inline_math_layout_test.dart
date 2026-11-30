import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_markdown_plus_latex/flutter_markdown_plus_latex.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadMathFonts);

  testWidgets('inline math stays on the same line as surrounding text', (
    tester,
  ) async {
    const preview = ValueKey<String>('inline math preview');
    const prefix = 'Before ';
    const suffix = ' after.';
    const paragraphText = '$prefix\uFFFC$suffix';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: preview,
              child: ColoredBox(
                color: Colors.white,
                child: SizedBox(
                  width: 360,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: MarkdownBody(
                      data: r'Before $x^2$ after.',
                      builders: {'latex': LatexElementBuilder()},
                      extensionSet: md.ExtensionSet(
                        [LatexBlockSyntax()],
                        [LatexInlineSyntax()],
                      ),
                      styleSheet: MarkdownStyleSheet(
                        p: const TextStyle(fontSize: 16, fontFamily: 'Ahem'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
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
}
