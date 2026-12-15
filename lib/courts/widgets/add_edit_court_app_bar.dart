import 'package:flutter/material.dart';

import 'action_button_widget.dart';

class AddEditCourtAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onExport;
  final VoidCallback onImport;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  const AddEditCourtAppBar({
    super.key,
    required this.onExport,
    required this.onImport,
    required this.onSave,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: true, // ✅ show back button
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.pop(context),
      ),
      backgroundColor: const Color(0xFF1E40AF),
      actions: [
        ActionButtonWidget(label: 'Export', icon: Icons.download, onPressed: onExport),
        ActionButtonWidget(label: 'Import', icon: Icons.upload, onPressed: onImport),
        ActionButtonWidget(label: 'Cancel', icon: Icons.close, onPressed: onCancel),
        ActionButtonWidget(label: 'Save', icon: Icons.save, onPressed: onSave),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
