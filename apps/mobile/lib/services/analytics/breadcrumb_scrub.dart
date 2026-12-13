import 'package:mobile/core/constants/redacted_fields.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Removes every redacted field from a breadcrumb's data, at any depth.
///
/// A top-level pass is not enough: Sentry's navigation breadcrumbs nest the
/// route's arguments under `to_arguments` / `from_arguments`, and go_router
/// puts a route's query parameters there. Opening an emailed reset link would
/// otherwise put its token in the next crash report.
///
/// Signature matches `SentryOptions.beforeBreadcrumb`.
Breadcrumb? scrubBreadcrumb(Breadcrumb? breadcrumb, [Hint? hint]) {
  final data = breadcrumb?.data;
  if (data != null) scrubRedactedFields(data);
  return breadcrumb;
}

/// Removes [kRedactedFieldNames] keys from [data] and every map nested in it,
/// in place. Matching is case-insensitive: header names arrive in mixed case
/// (`Set-Cookie`, `Authorization`) while the manifest spells them lowercase.
void scrubRedactedFields(Map<dynamic, dynamic> data) {
  data.removeWhere((key, _) => key is String && isRedactedField(key));
  for (final value in data.values) {
    if (value is Map) scrubRedactedFields(value);
    if (value is List) {
      for (final item in value) {
        if (item is Map) scrubRedactedFields(item);
      }
    }
  }
}

bool isRedactedField(String key) {
  final lowered = key.toLowerCase();
  return kRedactedFieldNames.any((field) => field.toLowerCase() == lowered);
}
