import 'package:markdown/markdown.dart';

class LatexBlockSyntax extends BlockSyntax {
  static final RegExp _singleLineBracket = RegExp(
    r'^ {0,3}\\\[(?!\s*\\\])((?:[^\\]|\\(?!\]))+)\\\][ \t]*$',
  );
  static final RegExp _startBracket = RegExp(r'^ {0,3}\\\[[ \t]*$');
  static final RegExp _endBracket = RegExp(r'^ {0,3}\\\][ \t]*$');
  static final RegExp _startDollar = RegExp(r'^ {0,3}(\${1,2})[ \t]*$');

  @override
  RegExp get pattern => RegExp(
    r'^ {0,3}(?:\${1,2}|\\\[)[ \t]*$|^ {0,3}\\\[(?!\s*\\\])(?:[^\\]|\\(?!\]))+\\\][ \t]*$',
  );

  LatexBlockSyntax() : super();

  @override
  bool canParse(BlockParser parser) {
    final line = parser.current.content;
    if (_singleLineBracket.hasMatch(line) || _startDollar.hasMatch(line)) {
      return true;
    }
    if (_startBracket.hasMatch(line)) {
      return _hasValidMultilineBracketBlock(parser);
    }
    return false;
  }

  bool _hasValidMultilineBracketBlock(BlockParser parser) {
    var hasNonWhitespaceContent = false;
    var offset = 1;
    while (true) {
      final nextLine = parser.peek(offset);
      if (nextLine == null) {
        // Unclosed \[ without a matching \] — do not swallow the document.
        return false;
      }
      final content = nextLine.content;
      if (_endBracket.hasMatch(content)) {
        return hasNonWhitespaceContent;
      }
      if (_startBracket.hasMatch(content)) {
        // Another opening \[ before closing \] means the outer \[ is unclosed.
        return false;
      }
      if (!hasNonWhitespaceContent && content.trim().isNotEmpty) {
        hasNonWhitespaceContent = true;
      }
      offset++;
    }
  }

  @override
  List<Line> parseChildLines(BlockParser parser) {
    final line = parser.current.content;

    // Single-line bracket form: \[ ... \]
    final single = _singleLineBracket.firstMatch(line);
    if (single != null) {
      parser.advance();
      return [Line(single.group(1) ?? '')];
    }

    // Multiline bracket form:
    // \[
    //   ...
    // \]
    if (_startBracket.hasMatch(line)) {
      final childLines = <Line>[];
      parser.advance(); // consume \[
      while (!parser.isDone) {
        final current = parser.current.content;
        if (_endBracket.hasMatch(current)) {
          parser.advance(); // consume \]
          break;
        }
        childLines.add(parser.current);
        parser.advance();
      }
      return childLines;
    }

    // Multiline dollar form:
    // $$
    //   ...
    // $$
    // or
    // $
    //   ...
    // $
    final m = _startDollar.firstMatch(line);
    final delimiter = m?.group(1);
    if (delimiter == null) {
      parser.advance();
      return const [];
    }

    final childLines = <Line>[];
    parser.advance(); // consume opening $ or $$

    while (!parser.isDone) {
      final current = parser.current.content.trim();
      if (current == delimiter) {
        parser.advance(); // consume closing delimiter
        break;
      }
      childLines.add(parser.current);
      parser.advance();
    }

    return childLines;
  }

  @override
  Node parse(BlockParser parser) {
    final lines = parseChildLines(parser);
    final content = lines.map((e) => e.content).join('\n').trim();
    final textElement = Element.text('latex', content);
    textElement.attributes['MathStyle'] = 'display';

    return Element('p', [textElement]);
  }
}
