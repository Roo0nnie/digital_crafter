import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/features/app_update/presentation/providers/update_status_provider.dart';
import 'package:mobile/l10n/l10n.dart';

/// Opens [storeUrl], or says so in a snackbar when no app could open it.
/// The URL itself is never shown.
Future<void> openStore(
  BuildContext context,
  WidgetRef ref,
  String storeUrl,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final message = context.l10n.updateStoreOpenFailed;
  final url = Uri.tryParse(storeUrl);
  var opened = false;
  if (url != null) {
    try {
      opened = await ref.read(storeLauncherProvider)(url);
    } on Object {
      opened = false;
    }
  }
  if (!opened) messenger?.showSnackBar(SnackBar(content: Text(message)));
}
