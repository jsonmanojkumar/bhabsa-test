import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../storefront/legacy_api.dart';
import '../../storefront/store_api.dart';

class AppUpdateDialog {
  static int _versionRank(String version) => version
          .split(RegExp(r'[-+]'))
          .first
          .split('.')
          .take(3)
          .toList()
          .asMap()
          .entries
          .fold(0, (rank, entry) {
        const weights = [1000000000000, 1000000, 1];
        return rank + (int.tryParse(entry.value) ?? 0) * weights[entry.key];
      });

  static Future<void> checkAndShow(BuildContext context) async {
    try {
      final alerts = object(await customerApi.request('/store/home-alerts'));
      if (context.mounted) await show(context, object(alerts['update']));
    } catch (_) {
      // The storefront remains usable if update settings are unavailable.
    }
  }

  static Uri? updateLink(Json update) {
    final linkKey = kIsWeb
        ? 'webUrl'
        : switch (defaultTargetPlatform) {
            TargetPlatform.android => 'androidUrl',
            TargetPlatform.iOS => 'iosUrl',
            _ => 'webUrl',
          };
    final url = Uri.tryParse(field(update, linkKey));
    return url?.scheme == 'https' && url!.hasAuthority ? url : null;
  }

  static Future<void> show(BuildContext context, Json update,
      {bool manual = false}) async {
    final url = updateLink(update);
    if (url == null) return;
    String current;
    try {
      current = (await PackageInfo.fromPlatform()).version;
    } catch (_) {
      if (context.mounted && manual) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
              content: Text('Could not check the installed version.')),
        );
      }
      return;
    }
    if (!context.mounted) return;
    if (!isAvailable(update, current)) {
      if (manual) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('You already have the latest version.')),
        );
      }
      return;
    }
    await Navigator.of(context, rootNavigator: true)
        .push(route(context, update, current));
  }

  static bool isAvailable(Json update, String current) {
    final latest = field(update, 'latestVersion');
    final minimum = field(update, 'minimumVersion');
    final threshold =
        update['mode'] == 'force' && minimum.isNotEmpty ? minimum : latest;
    return updateLink(update) != null &&
        _versionRank(current) < _versionRank(threshold);
  }

  static bool isRequired(Json update, String current) =>
      switch (update['mode']) {
        'force' => true,
        'optional' => false,
        _ =>
          _versionRank(current) < _versionRank(field(update, 'minimumVersion')),
      };

  static DialogRoute<void> route(
      BuildContext context, Json update, String current) {
    final required = isRequired(update, current);
    final latest = field(update, 'latestVersion');
    final url = updateLink(update)!;
    String? linkError;
    return DialogRoute<void>(
      context: context,
      barrierDismissible: !required,
      builder: (dialog) => PopScope(
        canPop: !required,
        child: StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            icon: const Icon(Icons.system_update_outlined),
            title: Text(field(update, 'title')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(field(update, 'message')),
                  const SizedBox(height: 12),
                  Text('$current → $latest'),
                  if (linkError != null) ...[
                    const SizedBox(height: 8),
                    Text(linkError!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  ],
                ],
              ),
            ),
            actions: [
              if (!required)
                TextButton(
                    onPressed: () => Navigator.pop(dialog),
                    child: const Text('Later')),
              FilledButton(
                onPressed: () async {
                  try {
                    if (await launchUrl(url,
                        mode: LaunchMode.externalApplication)) {
                      return;
                    }
                  } catch (_) {
                    // Present a retryable error inside the dialog.
                  }
                  if (context.mounted) {
                    setState(
                        () => linkError = 'Could not open the update link.');
                  }
                },
                child: Text(field(update, 'actionLabel').isEmpty
                    ? 'Update'
                    : field(update, 'actionLabel')),
              ),
            ],
          );
        }),
      ),
    );
  }
}
