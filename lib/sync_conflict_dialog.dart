import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'l10n/app_localizations.dart';

Future<String?> showSyncConflictDialog(
  BuildContext context, {
  required String? localTime,
  required String? cloudTime,
  bool oneDrive = false,
}) async {
  final strings = AppLocalizations.of(context)!;
  final provider = oneDrive ? strings.oneDriveLabel : strings.googleDriveLabel;
  final useCloud = oneDrive ? strings.useOneDrive : strings.useGoogleDrive;

  String formatTime(String? value) {
    final date = DateTime.tryParse(value ?? '');
    if (date == null) return strings.syncUnknownTime;
    final english = Localizations.localeOf(context).languageCode == 'en';
    final pattern = english ? 'MM/dd/yyyy HH:mm:ss' : 'dd/MM/yyyy HH:mm:ss';
    return DateFormat(pattern, 'en_US').format(date.toLocal());
  }

  final local = '${strings.syncLocalVersion}\n${formatTime(localTime)}';
  final cloud = '$provider\n${formatTime(cloudTime)}';
  final choice = await showDialog<String>(
    context: context,
    builder: (dialog) => AlertDialog(
      scrollable: true,
      title: Text(strings.syncConflictTitle),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(local),
          const SizedBox(height: 12),
          Text(cloud),
          const SizedBox(height: 16),
          Text(strings.syncConflictDescription),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: Text(strings.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialog, 'remote'),
          child: Text(useCloud),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, 'local'),
          child: Text(strings.useLocalLibrary),
        ),
      ],
    ),
  );
  if (choice == null || !context.mounted) return null;

  final keepLocal = choice == 'local';
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      scrollable: true,
      title: Text(keepLocal ? strings.useLocalLibrary : useCloud),
      content: Text(
        '${keepLocal ? local : cloud}\n\n'
        '${keepLocal ? strings.syncReplaceCloud : strings.syncReplaceLocal}',
      ),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(dialog).colorScheme.error,
            foregroundColor: Theme.of(dialog).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(strings.syncConfirm),
        ),
      ],
    ),
  );
  return confirmed == true ? choice : null;
}
