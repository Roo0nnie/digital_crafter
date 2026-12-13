import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/services/analytics/breadcrumb_scrub.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Breadcrumbs lose redacted fields at any depth, before the SDK stores them.
void main() {
  test('a navigation breadcrumb loses the token from the route arguments', () {
    // What SentryNavigatorObserver records when an emailed reset link opens:
    // go_router passes the link's query as the route's arguments.
    final crumb = RouteObserverBreadcrumb(
      navigationType: 'didPush',
      from: const RouteSettings(name: '/login'),
      to: const RouteSettings(
        name: '/reset-password',
        arguments: <String, String>{'token': 'SECRET-TOKEN', 'step': '2'},
      ),
    );

    final scrubbed = scrubBreadcrumb(crumb)!;

    expect(scrubbed.data?['to'], '/reset-password');
    expect(scrubbed.data?['to_arguments'], {'step': '2'});
    expect(scrubbed.data.toString(), isNot(contains('SECRET-TOKEN')));
  });

  test('nested maps and lists are scrubbed, case-insensitively', () {
    final data = <String, dynamic>{
      'Authorization': 'Bearer x',
      'outer': {
        'Email': 'a@test.dev',
        'list': [
          {'password': 'p', 'keep': 1},
        ],
      },
    };

    scrubRedactedFields(data);

    expect(data, {
      'outer': {
        'list': [
          {'keep': 1},
        ],
      },
    });
  });

  test('a breadcrumb without data passes through', () {
    final crumb = Breadcrumb(message: 'tap');
    expect(scrubBreadcrumb(crumb), same(crumb));
  });
}
