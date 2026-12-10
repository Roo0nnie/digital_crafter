import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/features/{{name.snakeCase()}}/data/datasources/{{name.snakeCase()}}_remote_data_source.dart';
import 'package:mobile/features/{{name.snakeCase()}}/data/repositories/{{name.snakeCase()}}_repository_impl.dart';
import 'package:mobile/features/{{name.snakeCase()}}/domain/entities/{{entity.snakeCase()}}.dart';

import '../../../../helpers/fake_http.dart';

{{name.pascalCase()}}RepositoryImpl _repositoryWith(FakeHttpAdapter adapter) =>
    {{name.pascalCase()}}RepositoryImpl(
      {{name.pascalCase()}}RemoteDataSource(fakeApiService(adapter)),
    );

void main() {
  test('fetchAll decodes the bare array into entities', () async {
    final repo = _repositoryWith(
      FakeHttpAdapter(
        body: [
          {'id': '1', 'name': 'first'},
        ],
      ),
    );

    expect(await repo.fetchAll(), const [
      {{entity.pascalCase()}}(id: '1', name: 'first'),
    ]);
  });

  test('fetchById requests the item path', () async {
    final adapter = FakeHttpAdapter(body: {'id': '42', 'name': 'answer'});

    final item = await _repositoryWith(adapter).fetchById('42');

    expect(item.id, '42');
    expect(adapter.lastRequest?.uri.path, endsWith('/{{name.paramCase()}}/42'));
  });

  test('an error status arrives as a typed failure', () {
    final repo = _repositoryWith(
      FakeHttpAdapter(statusCode: 404, body: {'code': 'NOT_FOUND'}),
    );

    expect(repo.fetchById('1'), throwsA(isA<NotFoundFailure>()));
  });

  test('a body that does not match the DTO is a ParseFailure', () {
    final repo = _repositoryWith(FakeHttpAdapter(body: {'unexpected': true}));

    expect(repo.fetchAll(), throwsA(isA<ParseFailure>()));
  });
}
