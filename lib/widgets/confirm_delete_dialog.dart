import 'package:flutter/material.dart';

import '../l10n/strings.dart';

Future<bool> confirmDelete(BuildContext context, {required String title}) async {
  final s = S.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      return AlertDialog(
        icon: Icon(Icons.delete_outline, color: scheme.error),
        title: Text(title),
        content: Text(s.deleteConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
          FilledButton(
            key: const Key('confirm_delete'),
            style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.delete),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
