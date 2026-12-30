import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/services/update_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  Future<String?> check(String current, http.Response response) async {
    final updates = UpdateService(MockClient((_) async => response), current);
    await updates.check();

    return updates.value;
  }

  http.Response release(String tag) => http.Response('{"tag_name":"$tag"}', 200);

  test('reports only a newer version', () async {
    expect(await check('0.2.1', release('v0.2.2')), '0.2.2');
    expect(await check('0.9.0', release('v0.10.0')), '0.10.0');
    expect(await check('0.9.9', release('v1.0.0')), '1.0.0');

    expect(await check('0.2.1', release('v0.2.1')), isNull);
    expect(await check('0.10.0', release('v0.9.0')), isNull);
    expect(await check('1.0.0', release('v0.9.9')), isNull);
  });

  test('ignores answers it cannot use', () async {
    for (final tag in ['0.3.0', 'v0.3', 'v0.3.0-beta', 'v0.3.0/../../other', 'nightly']) {
      expect(await check('0.2.1', release(tag)), isNull, reason: tag);
    }

    expect(await check('0.2.1', http.Response('{"tag_name":"v0.3.0"}', 403)), isNull);
    expect(await check('0.2.1', http.Response('<html>', 200)), isNull);
    expect(await check('0.2.1', http.Response('[]', 200)), isNull);
  });

  test('stays quiet when offline', () async {
    final updates = UpdateService(MockClient((_) async => throw http.ClientException('offline')), '0.2.1');
    await updates.check();

    expect(updates.value, isNull);
  });

  test('asks once per start, without account data, and not at all without a version', () async {
    final requests = <http.BaseRequest>[];
    final client = MockClient((request) async {
      requests.add(request);
      return release('v0.3.0');
    });

    await UpdateService(client, '').check();
    expect(requests, isEmpty);

    final updates = UpdateService(client, '0.2.1');
    await updates.check();
    updates.dismiss();
    await updates.check();

    expect(requests, hasLength(1));
    expect(requests.single.headers.keys.map((name) => name.toLowerCase()), isNot(contains('authorization')));
    expect(updates.value, isNull);
  });

  test('links to the release on GitHub', () {
    expect(
      UpdateService.releasePage('0.3.0').toString(),
      'https://github.com/luxuling/holloww/releases/tag/v0.3.0',
    );
  });
}
