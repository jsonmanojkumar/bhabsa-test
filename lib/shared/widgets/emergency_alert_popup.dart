import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../storefront/store_api.dart';

DialogRoute<void> emergencyAlertRoute(BuildContext context, Json notice) {
  final rawUrl = Uri.tryParse(field(notice, 'actionUrl'));
  final url =
      rawUrl?.scheme == 'https' && rawUrl!.host.isNotEmpty ? rawUrl : null;
  final action = field(notice, 'actionLabel');
  final dismiss = field(notice, 'dismissLabel');
  var linkFailed = false;
  return DialogRoute<void>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, setState) {
        final colors = Theme.of(context).colorScheme;
        final (icon, color) = switch (notice['severity']) {
          'info' => (Icons.info_outline, colors.primary),
          'critical' => (Icons.crisis_alert, colors.error),
          _ => (Icons.warning_amber_rounded, colors.error),
        };
        return AlertDialog(
          icon: Icon(icon, color: color),
          title: Text(field(notice, 'title')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(field(notice, 'message')),
                if (linkFailed) ...[
                  const SizedBox(height: 8),
                  Text('Could not open the link.',
                      style: TextStyle(color: colors.error)),
                ],
              ],
            ),
          ),
          actions: [
            if (url != null) ...[
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(dismiss.isEmpty ? 'Close' : dismiss),
              ),
              FilledButton.icon(
                onPressed: () async {
                  try {
                    if (await launchUrl(url,
                        mode: LaunchMode.externalApplication)) {
                      return;
                    }
                  } catch (_) {
                    // Leave the notice visible so the action can be retried.
                  }
                  if (context.mounted) setState(() => linkFailed = true);
                },
                icon: const Icon(Icons.open_in_new),
                label: Text(action.isEmpty ? 'Learn more' : action),
              ),
            ] else
              FilledButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(dismiss.isNotEmpty
                    ? dismiss
                    : action.isEmpty
                        ? 'OK'
                        : action),
              ),
          ],
        );
      },
    ),
  );
}
