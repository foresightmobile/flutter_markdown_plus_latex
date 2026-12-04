import 'package:flutter/widgets.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:markdown/markdown.dart' as md;

class LatexElementBuilder extends MarkdownElementBuilder {
  LatexElementBuilder({this.textStyle, this.textScaleFactor});

  /// The style to apply to the text.
  final TextStyle? textStyle;

  /// The text scale factor to apply to the text.
  ///
  /// For inline math ([MathStyle.text]), the enclosing paragraph already applies
  /// the ambient [TextScaler] to the [WidgetSpan] child, so `1` is passed to
  /// [Math.tex] when this is `null` to prevent double scaling; an explicit
  /// value multiplies the paragraph's ambient [TextScaler]. For display math
  /// ([MathStyle.display]), this value is passed directly to [Math.tex].
  final double? textScaleFactor;

  @override
  Widget visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final String text = element.textContent;
    if (text.trim().isEmpty) {
      return const SizedBox();
    }

    MathStyle mathStyle;
    switch (element.attributes['MathStyle']) {
      case 'text':
        mathStyle = MathStyle.text;
      case 'display':
        mathStyle = MathStyle.display;
      default:
        mathStyle = MathStyle.text;
    }

    final Widget scrollableMath = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.antiAlias,
      child: Math.tex(
        text,
        textStyle: textStyle,
        mathStyle: mathStyle,
        textScaleFactor: mathStyle == MathStyle.display
            ? textScaleFactor
            : (textScaleFactor ?? 1),
      ),
    );

    // Block math: scrollable container directly is appropriate.
    if (mathStyle == MathStyle.display) {
      return scrollableMath;
    }

    // Inline math: return Text.rich so flutter_markdown_plus's
    // _mergeInlineChildren can recognise it as a text widget and merge it
    // with adjacent text spans into a single RichText. Returning an opaque
    // widget (e.g. SingleChildScrollView) directly breaks the merge chain and
    // causes each surrounding text segment to become a full-width RichText,
    // producing unwanted line breaks around inline math expressions.
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            // Neutralize ambient MediaQuery text scaling inside the WidgetSpan
            // so RenderParagraph's own TextScaler applies once to both Math.tex
            // and its SelectableText parse-error fallback.
            child: MediaQuery.withNoTextScaling(child: scrollableMath),
          ),
        ],
      ),
    );
  }
}
