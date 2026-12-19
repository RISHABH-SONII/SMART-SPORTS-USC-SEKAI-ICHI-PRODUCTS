import 'package:flutter/material.dart';

enum UnsavedChangesAction { save, discard, cancel }

Future<UnsavedChangesAction> showUnsavedChangesDialog(
  BuildContext context,
) async {
  final result = await showDialog<UnsavedChangesAction>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('Unsaved Changes'),
      content: const Text(
        'You have unsaved changes. What would you like to do?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(UnsavedChangesAction.cancel),
          child: const Text('Keep Editing'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(UnsavedChangesAction.discard),
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          child: const Text('Discard'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(UnsavedChangesAction.save),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  return result ?? UnsavedChangesAction.cancel;
}
