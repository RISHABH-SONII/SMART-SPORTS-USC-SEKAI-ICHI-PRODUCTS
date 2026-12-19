import 'package:flutter/material.dart';

/// Style representation for a single character in [RichTextEditingController].
class CharStyle {
  final bool isBold;
  final bool isItalic;
  final bool isUnderline;
  final bool isStrikethrough;
  final String heading; // 'paragraph', 'heading1', 'heading2'

  const CharStyle({
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    this.isStrikethrough = false,
    this.heading = 'paragraph',
  });

  CharStyle copyWith({
    bool? isBold,
    bool? isItalic,
    bool? isUnderline,
    bool? isStrikethrough,
    String? heading,
  }) {
    return CharStyle(
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      isUnderline: isUnderline ?? this.isUnderline,
      isStrikethrough: isStrikethrough ?? this.isStrikethrough,
      heading: heading ?? this.heading,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CharStyle &&
          runtimeType == other.runtimeType &&
          isBold == other.isBold &&
          isItalic == other.isItalic &&
          isUnderline == other.isUnderline &&
          isStrikethrough == other.isStrikethrough &&
          heading == other.heading;

  @override
  int get hashCode =>
      Object.hash(isBold, isItalic, isUnderline, isStrikethrough, heading);
}

/// A specialized [TextEditingController] that manages per-character styling
/// and renders styled [TextSpan]s in Flutter's [TextField].
///
/// Supports:
/// - Applying style only to selected text when text is selected.
/// - Applying style to all text when no text is selected.
/// - Bold, Italic, Underline, Strikethrough, Heading (Paragraph, Heading 1, Heading 2).
class RichTextEditingController extends TextEditingController {
  List<CharStyle> _charStyles = [];
  String _lastText = '';
  CharStyle? _typingStyleOverride;
  int _lastSelectionOffset = -1;

  RichTextEditingController({super.text}) {
    _syncStylesWithText();
    addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final textChanged = text != _lastText;
    if (textChanged) {
      _syncStylesWithText();
      _lastText = text;
    }

    if (!textChanged &&
        selection.isValid &&
        selection.isCollapsed &&
        selection.start != _lastSelectionOffset) {
      _lastSelectionOffset = selection.start;
      _typingStyleOverride = null;
    } else if (selection.isValid && selection.isCollapsed) {
      _lastSelectionOffset = selection.start;
    }
  }

  CharStyle get currentTypingStyle {
    if (_typingStyleOverride != null) {
      return _typingStyleOverride!;
    }
    if (text.isEmpty || !selection.isValid || selection.start < 0) {
      return const CharStyle();
    }
    if (selection.start < selection.end) {
      final idx = selection.start.clamp(0, _charStyles.length - 1);
      return _charStyles.isNotEmpty ? _charStyles[idx] : const CharStyle();
    }
    final pos = selection.start;
    if (pos == 0) {
      return _charStyles.isNotEmpty ? _charStyles[0] : const CharStyle();
    }
    if (pos - 1 < text.length &&
        (text[pos - 1] == '\n' || text[pos - 1] == '\r')) {
      return const CharStyle();
    }
    if (pos - 1 < _charStyles.length) {
      return _charStyles[pos - 1];
    }
    return const CharStyle();
  }

  void _syncStylesWithText() {
    final newText = text;
    final oldText = _lastText;

    if (newText == oldText && _charStyles.length == newText.length) return;

    if (newText.isEmpty) {
      _charStyles = [];
      _lastText = '';
      _typingStyleOverride = null;
      return;
    }

    if (oldText.isEmpty || _charStyles.length != oldText.length) {
      _charStyles = List.generate(newText.length, (_) => const CharStyle());
      _lastText = newText;
      return;
    }

    int prefix = 0;
    while (prefix < oldText.length &&
        prefix < newText.length &&
        oldText[prefix] == newText[prefix]) {
      prefix++;
    }

    int suffix = 0;
    while (suffix < (oldText.length - prefix) &&
        suffix < (newText.length - prefix) &&
        oldText[oldText.length - 1 - suffix] ==
            newText[newText.length - 1 - suffix]) {
      suffix++;
    }

    int oldDeletedLen = oldText.length - prefix - suffix;
    int newInsertedLen = newText.length - prefix - suffix;

    if (oldDeletedLen < 0) oldDeletedLen = 0;
    if (newInsertedLen < 0) newInsertedLen = 0;

    final CharStyle inheritStyle = currentTypingStyle;

    final newList = <CharStyle>[];
    newList.addAll(_charStyles.take(prefix));
    for (int i = 0; i < newInsertedLen; i++) {
      newList.add(inheritStyle);
    }
    int skipCount = prefix + oldDeletedLen;
    if (skipCount >= 0 && skipCount <= _charStyles.length) {
      newList.addAll(_charStyles.skip(skipCount));
    }

    if (newList.length != newText.length) {
      _charStyles = List.generate(
        newText.length,
        (i) => i < newList.length ? newList[i] : const CharStyle(),
      );
    } else {
      _charStyles = newList;
    }

    _lastText = newText;
  }

  bool _hasStyle(CharStyle cs, String type) {
    switch (type.toLowerCase()) {
      case 'bold':
        return cs.isBold;
      case 'italic':
        return cs.isItalic;
      case 'underline':
        return cs.isUnderline;
      case 'strikethrough':
        return cs.isStrikethrough;
      default:
        return false;
    }
  }

  CharStyle _toggleCharStyle(CharStyle cs, String type, bool value) {
    switch (type.toLowerCase()) {
      case 'bold':
        return cs.copyWith(isBold: value);
      case 'italic':
        return cs.copyWith(isItalic: value);
      case 'underline':
        return cs.copyWith(isUnderline: value);
      case 'strikethrough':
        return cs.copyWith(isStrikethrough: value);
      default:
        return cs;
    }
  }

  /// Toggles style ([type] can be 'bold', 'italic', 'underline', 'strikethrough').
  ///
  /// - When text is selected (`selection.start != selection.end`), only the
  ///   selected text range is updated.
  /// - When no text is selected, the style is toggled for ALL text in the field.
  void toggleStyle(String type) {
    if (_charStyles.length != text.length) {
      _syncStylesWithText();
    }

    final bool hasSelection =
        selection.isValid &&
        selection.start >= 0 &&
        selection.end >= 0 &&
        selection.start != selection.end;

    int start;
    int end;

    if (hasSelection) {
      start = selection.start;
      end = selection.end;
      if (start > end) {
        final temp = start;
        start = end;
        end = temp;
      }
      start = start.clamp(0, text.length);
      end = end.clamp(0, text.length);
    } else {
      // If no text is selected, apply to ALL text!
      start = 0;
      end = text.length;
    }

    if (text.isEmpty) {
      final current = currentTypingStyle;
      final currentHas = _hasStyle(current, type);
      _typingStyleOverride = _toggleCharStyle(current, type, !currentHas);
      notifyListeners();
      return;
    }

    // Check if all characters in the target range already have the style
    bool allHaveStyle = true;
    for (int i = start; i < end; i++) {
      if (i >= _charStyles.length) break;
      if (!_hasStyle(_charStyles[i], type)) {
        allHaveStyle = false;
        break;
      }
    }

    final bool targetState = !allHaveStyle;

    for (int i = start; i < end; i++) {
      if (i >= _charStyles.length) break;
      _charStyles[i] = _toggleCharStyle(_charStyles[i], type, targetState);
    }

    final current = currentTypingStyle;
    _typingStyleOverride = _toggleCharStyle(current, type, targetState);

    notifyListeners();
  }

  /// Sets the heading level for the selected text (or all text if no selection).
  /// [heading] can be 'paragraph', 'heading1', 'heading2'.
  void setHeading(String heading) {
    if (_charStyles.length != text.length) {
      _syncStylesWithText();
    }

    final bool hasSelection =
        selection.isValid &&
        selection.start >= 0 &&
        selection.end >= 0 &&
        selection.start != selection.end;

    int start;
    int end;

    if (hasSelection) {
      start = selection.start;
      end = selection.end;
      if (start > end) {
        final temp = start;
        start = end;
        end = temp;
      }
      start = start.clamp(0, text.length);
      end = end.clamp(0, text.length);
    } else {
      // If no text is selected, apply to ALL text!
      start = 0;
      end = text.length;
    }

    if (text.isEmpty) {
      final current = currentTypingStyle;
      _typingStyleOverride = current.copyWith(heading: heading);
      notifyListeners();
      return;
    }

    for (int i = start; i < end; i++) {
      if (i >= _charStyles.length) break;
      _charStyles[i] = _charStyles[i].copyWith(heading: heading);
    }

    final current = currentTypingStyle;
    _typingStyleOverride = current.copyWith(heading: heading);

    notifyListeners();
  }

  /// Checks whether [type] is currently active for the selection or cursor.
  bool isStyleActive(String type) {
    if (text.isEmpty) {
      return _hasStyle(currentTypingStyle, type);
    }

    if (_charStyles.length != text.length) {
      _syncStylesWithText();
    }

    final bool hasSelection =
        selection.isValid &&
        selection.start >= 0 &&
        selection.end >= 0 &&
        selection.start != selection.end;

    if (hasSelection) {
      int start = selection.start;
      int end = selection.end;
      if (start > end) {
        final temp = start;
        start = end;
        end = temp;
      }
      start = start.clamp(0, text.length);
      end = end.clamp(0, text.length);

      if (start == end) {
        return _hasStyle(currentTypingStyle, type);
      }

      for (int i = start; i < end; i++) {
        if (i >= _charStyles.length) break;
        if (!_hasStyle(_charStyles[i], type)) {
          return false;
        }
      }
      return true;
    }

    if (_typingStyleOverride != null) {
      return _hasStyle(_typingStyleOverride!, type);
    }

    if (_charStyles.isNotEmpty) {
      bool allHave = true;
      for (final cs in _charStyles) {
        if (!_hasStyle(cs, type)) {
          allHave = false;
          break;
        }
      }
      if (allHave) return true;
    }

    return _hasStyle(currentTypingStyle, type);
  }

  /// Returns current heading level at cursor or selection.
  String get currentHeading {
    if (_typingStyleOverride != null) {
      return _typingStyleOverride!.heading;
    }
    if (text.isEmpty) return 'paragraph';

    if (selection.isValid && selection.start != selection.end) {
      int start = selection.start.clamp(0, text.length);
      int end = selection.end.clamp(0, text.length);
      if (start > end) {
        final t = start;
        start = end;
        end = t;
      }
      if (start < _charStyles.length) {
        return _charStyles[start].heading;
      }
    }

    return currentTypingStyle.heading;
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final defaultStyle =
        style ??
        const TextStyle(
          fontSize: 12,
          fontFamily: 'Poppins',
          color: Color(0xFF1E293B),
          height: 1.8,
        );

    final String currentText = text;
    if (currentText.isEmpty) {
      return TextSpan(text: '', style: defaultStyle);
    }

    if (_charStyles.length != currentText.length) {
      _syncStylesWithText();
    }

    final bool hasComposing =
        withComposing &&
        value.isComposingRangeValid &&
        value.composing.start >= 0 &&
        value.composing.end <= currentText.length &&
        value.composing.start < value.composing.end;

    final int compStart = hasComposing ? value.composing.start : -1;
    final int compEnd = hasComposing ? value.composing.end : -1;

    final List<InlineSpan> spans = [];
    int start = 0;

    while (start < currentText.length) {
      final CharStyle currentStyle = start < _charStyles.length
          ? _charStyles[start]
          : const CharStyle();
      final bool isComp = hasComposing && start >= compStart && start < compEnd;

      int end = start + 1;
      while (end < currentText.length) {
        final CharStyle nextStyle = end < _charStyles.length
            ? _charStyles[end]
            : const CharStyle();
        final bool nextComp = hasComposing && end >= compStart && end < compEnd;
        if (nextStyle != currentStyle || nextComp != isComp) break;
        end++;
      }

      final String segment = currentText.substring(start, end);
      final bool underline = currentStyle.isUnderline || isComp;
      final bool strikethrough = currentStyle.isStrikethrough;

      TextDecoration decoration = TextDecoration.none;
      if (underline && strikethrough) {
        decoration = TextDecoration.combine([
          TextDecoration.underline,
          TextDecoration.lineThrough,
        ]);
      } else if (underline) {
        decoration = TextDecoration.underline;
      } else if (strikethrough) {
        decoration = TextDecoration.lineThrough;
      }

      double fontSize = 12.0;
      FontWeight fontWeight = defaultStyle.fontWeight ?? FontWeight.w500;

      if (currentStyle.heading == 'heading1') {
        fontSize = 16.0;
        fontWeight = FontWeight.bold;
      } else if (currentStyle.heading == 'heading2') {
        fontSize = 14.0;
        fontWeight = currentStyle.isBold ? FontWeight.bold : FontWeight.w600;
      } else {
        fontSize = defaultStyle.fontSize ?? 12.0;
        fontWeight = currentStyle.isBold
            ? FontWeight.bold
            : (defaultStyle.fontWeight ?? FontWeight.w500);
      }

      spans.add(
        TextSpan(
          text: segment,
          style: defaultStyle.copyWith(
            fontSize: fontSize,
            fontWeight: fontWeight,
            fontStyle: currentStyle.isItalic
                ? FontStyle.italic
                : FontStyle.normal,
            decoration: decoration,
          ),
        ),
      );

      start = end;
    }

    return TextSpan(style: defaultStyle, children: spans);
  }

  /// Converts styled characters to basic HTML markup.
  String toHtml() {
    final String currentText = text;
    if (currentText.isEmpty) return '';

    final StringBuffer buffer = StringBuffer();
    int start = 0;

    while (start < currentText.length) {
      final CharStyle cs = start < _charStyles.length
          ? _charStyles[start]
          : const CharStyle();

      int end = start + 1;
      while (end < currentText.length) {
        final CharStyle nextCs = end < _charStyles.length
            ? _charStyles[end]
            : const CharStyle();
        if (nextCs != cs) break;
        end++;
      }

      String segment = currentText.substring(start, end);
      if (cs.isBold) segment = '<b>$segment</b>';
      if (cs.isItalic) segment = '<i>$segment</i>';
      if (cs.isUnderline) segment = '<u>$segment</u>';
      if (cs.isStrikethrough) segment = '<s>$segment</s>';
      if (cs.heading == 'heading1') {
        segment = '<h1>$segment</h1>';
      } else if (cs.heading == 'heading2') {
        segment = '<h2>$segment</h2>';
      }

      buffer.write(segment);
      start = end;
    }

    return buffer.toString();
  }

  /// Parses basic HTML markup and sets the controller's styled text.
  void setHtml(String htmlText) {
    if (htmlText.isEmpty) {
      text = '';
      _charStyles = [];
      _lastText = '';
      return;
    }

    final RegExp tagRegExp = RegExp(
      r'</?(b|i|u|s|h1|h2)>',
      caseSensitive: false,
    );
    final StringBuffer plainTextBuffer = StringBuffer();
    final List<CharStyle> styles = [];

    bool isBold = false;
    bool isItalic = false;
    bool isUnderline = false;
    bool isStrikethrough = false;
    String heading = 'paragraph';

    int lastIndex = 0;
    for (final Match match in tagRegExp.allMatches(htmlText)) {
      if (match.start > lastIndex) {
        final content = htmlText.substring(lastIndex, match.start);
        plainTextBuffer.write(content);
        final cs = CharStyle(
          isBold: isBold,
          isItalic: isItalic,
          isUnderline: isUnderline,
          isStrikethrough: isStrikethrough,
          heading: heading,
        );
        for (int i = 0; i < content.length; i++) {
          styles.add(cs);
        }
      }

      final tag = match.group(0)!.toLowerCase();
      final isClosing = tag.startsWith('</');
      final tagName = match.group(1)!.toLowerCase();

      switch (tagName) {
        case 'b':
          isBold = !isClosing;
          break;
        case 'i':
          isItalic = !isClosing;
          break;
        case 'u':
          isUnderline = !isClosing;
          break;
        case 's':
          isStrikethrough = !isClosing;
          break;
        case 'h1':
          heading = isClosing ? 'paragraph' : 'heading1';
          break;
        case 'h2':
          heading = isClosing ? 'paragraph' : 'heading2';
          break;
      }

      lastIndex = match.end;
    }

    if (lastIndex < htmlText.length) {
      final content = htmlText.substring(lastIndex);
      plainTextBuffer.write(content);
      final cs = CharStyle(
        isBold: isBold,
        isItalic: isItalic,
        isUnderline: isUnderline,
        isStrikethrough: isStrikethrough,
        heading: heading,
      );
      for (int i = 0; i < content.length; i++) {
        styles.add(cs);
      }
    }

    text = plainTextBuffer.toString();
    _charStyles = styles;
    _lastText = text;
    _typingStyleOverride = null;
    notifyListeners();
  }

  @override
  void dispose() {
    removeListener(_onTextChanged);
    super.dispose();
  }
}
