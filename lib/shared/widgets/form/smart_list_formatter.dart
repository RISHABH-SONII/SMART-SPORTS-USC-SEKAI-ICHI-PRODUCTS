import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SmartListTextInputFormatter extends TextInputFormatter {
  final VoidCallback? onListDeactivated;
  final VoidCallback? onNumberedListContinued;
  final VoidCallback? onBulletListContinued;
  final bool Function()? isNumberedListActive;
  final bool Function()? isBulletListActive;

  SmartListTextInputFormatter({
    this.onListDeactivated,
    this.onNumberedListContinued,
    this.onBulletListContinued,
    this.isNumberedListActive,
    this.isBulletListActive,
  });

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // 1. Check if user pressed Enter (newline inserted)
    if (newValue.text.length > oldValue.text.length) {
      final changeStart =
          oldValue.selection.isValid && oldValue.selection.start >= 0
              ? oldValue.selection.start
              : _findFirstDiff(oldValue.text, newValue.text);

      final insertedLength = newValue.text.length - oldValue.text.length;
      if (changeStart >= 0 &&
          changeStart + insertedLength <= newValue.text.length) {
        final insertedText = newValue.text.substring(
          changeStart,
          changeStart + insertedLength,
        );

        if (insertedText == '\n' || insertedText == '\r\n') {
          return _handleNewline(
            oldValue,
            newValue,
            changeStart,
            insertedLength,
          );
        }
      }
    }

    // 2. Check if user pressed Backspace on an empty list prefix (e.g. "1. " or "• ")
    if (newValue.text.length < oldValue.text.length &&
        oldValue.selection.isCollapsed &&
        oldValue.selection.baseOffset > 0) {
      final deletedOffset = oldValue.selection.baseOffset;
      final lineStart = oldValue.text.lastIndexOf('\n', deletedOffset - 1) + 1;
      final lineBeforeCursor = oldValue.text.substring(lineStart, deletedOffset);

      final emptyPrefixMatch =
          RegExp(r'^(\s*)(\d+\.|[•\-\*])\s$').firstMatch(lineBeforeCursor);
      if (emptyPrefixMatch != null) {
        final beforeLine = oldValue.text.substring(0, lineStart);
        final afterCursor = oldValue.text.substring(deletedOffset);
        onListDeactivated?.call();
        return TextEditingValue(
          text: '$beforeLine$afterCursor',
          selection: TextSelection.collapsed(offset: lineStart),
        );
      }
    }

    return newValue;
  }

  int _findFirstDiff(String a, String b) {
    int i = 0;
    while (i < a.length && i < b.length && a[i] == b[i]) {
      i++;
    }
    return i;
  }

  TextEditingValue _handleNewline(
    TextEditingValue oldValue,
    TextEditingValue newValue,
    int changeStart,
    int insertedLength,
  ) {
    final textBeforeNewline = newValue.text.substring(0, changeStart);
    final lastNewlineIndex = textBeforeNewline.lastIndexOf('\n');
    final lineStart = lastNewlineIndex == -1 ? 0 : lastNewlineIndex + 1;
    final currentLine = textBeforeNewline.substring(lineStart);

    // Case A: Empty numbered item, e.g. "2. " or "1. "
    final emptyNumbered =
        RegExp(r'^(\s*)(\d+)\.\s*$').firstMatch(currentLine);
    // Case B: Empty bullet item, e.g. "• " or "- " or "* "
    final emptyBullet =
        RegExp(r'^(\s*)([•\-\*])\s*$').firstMatch(currentLine);

    if (emptyNumbered != null || emptyBullet != null) {
      // User pressed Enter on empty list item -> Exit list mode!
      final beforeLine = newValue.text.substring(0, lineStart);
      final afterNewline = newValue.text.substring(changeStart + insertedLength);

      onListDeactivated?.call();

      return TextEditingValue(
        text: '$beforeLine$afterNewline',
        selection: TextSelection.collapsed(offset: lineStart),
      );
    }

    // Case C: Non-empty numbered item, e.g. "1. testing"
    final numberedMatch =
        RegExp(r'^(\s*)(\d+)\.\s+(.*)$').firstMatch(currentLine);
    if (numberedMatch != null) {
      final indent = numberedMatch.group(1) ?? '';
      final currentNum =
          int.tryParse(numberedMatch.group(2) ?? '1') ?? 1;
      final nextNum = currentNum + 1;
      final nextPrefix = '$indent$nextNum. ';

      onNumberedListContinued?.call();

      final before = newValue.text.substring(0, changeStart + insertedLength);
      final after = newValue.text.substring(changeStart + insertedLength);
      final updatedAfter = _renumberSubsequent(after, nextNum);

      final newText = '$before$nextPrefix$updatedAfter';
      final newCursorPos = changeStart + insertedLength + nextPrefix.length;

      return TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newCursorPos),
      );
    }

    // Case D: Non-empty bullet item, e.g. "• testing"
    final bulletMatch =
        RegExp(r'^(\s*)([•\-\*])\s+(.*)$').firstMatch(currentLine);
    if (bulletMatch != null) {
      final indent = bulletMatch.group(1) ?? '';
      final bulletChar = bulletMatch.group(2) ?? '•';
      final nextPrefix = '$indent$bulletChar ';

      onBulletListContinued?.call();

      final before = newValue.text.substring(0, changeStart + insertedLength);
      final after = newValue.text.substring(changeStart + insertedLength);

      final newText = '$before$nextPrefix$after';
      final newCursorPos = changeStart + insertedLength + nextPrefix.length;

      return TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newCursorPos),
      );
    }

    // Case E: Toolbar button says Numbered List is active
    if (isNumberedListActive?.call() == true) {
      const nextPrefix = '1. ';
      onNumberedListContinued?.call();
      final before = newValue.text.substring(0, changeStart + insertedLength);
      final after = newValue.text.substring(changeStart + insertedLength);
      final newText = '$before$nextPrefix$after';
      final newCursorPos = changeStart + insertedLength + nextPrefix.length;
      return TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newCursorPos),
      );
    }

    // Case F: Toolbar button says Bullet List is active
    if (isBulletListActive?.call() == true) {
      const nextPrefix = '• ';
      onBulletListContinued?.call();
      final before = newValue.text.substring(0, changeStart + insertedLength);
      final after = newValue.text.substring(changeStart + insertedLength);
      final newText = '$before$nextPrefix$after';
      final newCursorPos = changeStart + insertedLength + nextPrefix.length;
      return TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newCursorPos),
      );
    }

    return newValue;
  }

  String _renumberSubsequent(String afterText, int insertedNum) {
    if (afterText.isEmpty) return afterText;
    final lines = afterText.split('\n');
    int expectedOldNum = insertedNum;
    bool modified = false;

    for (int i = 0; i < lines.length; i++) {
      final match = RegExp(r'^(\s*)(\d+)\.\s+(.*)$').firstMatch(lines[i]);
      if (match != null) {
        final currentNum = int.tryParse(match.group(2) ?? '');
        if (currentNum != null && currentNum == expectedOldNum) {
          final indent = match.group(1) ?? '';
          final rest = match.group(3) ?? '';
          final newNum = currentNum + 1;
          lines[i] = '$indent$newNum. $rest';
          expectedOldNum++;
          modified = true;
        } else {
          break;
        }
      } else {
        break;
      }
    }

    return modified ? lines.join('\n') : afterText;
  }
}

void applySmartLinePrefix({
  required TextEditingController controller,
  required String type,
  required bool isNumberedList,
  required bool isBulletList,
  required void Function({required bool isNumberedList, required bool isBulletList}) onStateChanged,
}) {
  final text = controller.text;
  final selection = controller.selection;

  int start = selection.isValid && selection.start >= 0 ? selection.start : 0;
  int end = selection.isValid && selection.end >= 0 ? selection.end : text.length;

  // If no text is selected, apply to the current line where cursor is.
  if (start == end && text.isNotEmpty) {
    final lineStart = text.lastIndexOf('\n', start > 0 ? start - 1 : 0);
    start = lineStart == -1 ? 0 : lineStart + 1;
    final lineEnd = text.indexOf('\n', end);
    end = lineEnd == -1 ? text.length : lineEnd;
  }

  String selectedText = text.substring(start, end);

  bool isAdding = false;
  bool newIsBullet = isBulletList;
  bool newIsNumbered = isNumberedList;

  if (type == 'bullet') {
    isAdding = !isBulletList;
    newIsBullet = !isBulletList;
    if (newIsBullet) newIsNumbered = false;
  } else if (type == 'number') {
    isAdding = !isNumberedList;
    newIsNumbered = !isNumberedList;
    if (newIsNumbered) newIsBullet = false;
  }

  onStateChanged(isNumberedList: newIsNumbered, isBulletList: newIsBullet);

  if (text.isEmpty && isAdding) {
    String prefix = type == 'bullet' ? '• ' : '1. ';
    controller.value = TextEditingValue(
      text: prefix,
      selection: TextSelection.collapsed(offset: prefix.length),
    );
    return;
  }

  List<String> lines = selectedText.split('\n');
  for (int i = 0; i < lines.length; i++) {
    String line = lines[i];
    line = line.replaceFirst(RegExp(r'^•\s*'), '');
    line = line.replaceFirst(RegExp(r'^\d+\.\s*'), '');
    line = line.replaceFirst(RegExp(r'^>\s*'), '');

    if (isAdding) {
      if (type == 'bullet') {
        line = '• $line';
      } else if (type == 'number') {
        int startNum = i + 1;
        if (i == 0 && start > 0) {
          final prevNewline = text.lastIndexOf('\n', start - 2);
          final prevLineStart = prevNewline == -1 ? 0 : prevNewline + 1;
          final prevLine = text.substring(prevLineStart, start - 1);
          final prevMatch = RegExp(r'^\s*(\d+)\.').firstMatch(prevLine);
          if (prevMatch != null) {
            final prevNum = int.tryParse(prevMatch.group(1) ?? '');
            if (prevNum != null) {
              startNum = prevNum + 1;
            }
          }
        }
        line = '$startNum. $line';
      }
    }
    lines[i] = line;
  }
  String newSelectedText = lines.join('\n');

  String newText =
      text.substring(0, start) + newSelectedText + text.substring(end);

  TextSelection newSelection;
  if (selection.isValid &&
      selection.start == selection.end &&
      text.isNotEmpty) {
    newSelection = TextSelection.collapsed(
      offset: (start + newSelectedText.length).clamp(0, newText.length),
    );
  } else {
    newSelection = TextSelection(
      baseOffset: start,
      extentOffset: (start + newSelectedText.length).clamp(0, newText.length),
    );
  }

  controller.value = TextEditingValue(
    text: newText,
    selection: newSelection,
  );
}

void updateListStateFromCursor({
  required TextEditingController controller,
  required bool currentIsNumbered,
  required bool currentIsBullet,
  required void Function({required bool isNumberedList, required bool isBulletList}) onStateChanged,
}) {
  final text = controller.text;
  final selection = controller.selection;
  if (!selection.isValid || selection.start < 0) return;

  final cursor = selection.extentOffset;
  final lineStart = text.lastIndexOf('\n', cursor > 0 ? cursor - 1 : 0);
  final actualStart = lineStart == -1 ? 0 : lineStart + 1;
  final lineEnd = text.indexOf('\n', cursor);
  final actualEnd = lineEnd == -1 ? text.length : lineEnd;

  if (actualStart <= actualEnd) {
    final currentLine = text.substring(actualStart, actualEnd);
    final isNum = RegExp(r'^\s*\d+\.').hasMatch(currentLine);
    final isBullet = RegExp(r'^\s*[•\-\*]').hasMatch(currentLine);

    if (currentLine.trim().isNotEmpty) {
      if (isNum != currentIsNumbered || isBullet != currentIsBullet) {
        onStateChanged(isNumberedList: isNum, isBulletList: isBullet);
      }
    }
  }
}
