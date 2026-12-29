import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/utils/loaders.dart';

void main() {
  PagedLoader<String> create(Future<LoadedPage<String>> Function(int page) read) =>
      PagedLoader(read: read, keyOf: (item) => item);

  test('loads pages in order until the last one', () async {
    final pages = <int>[];
    final loader = create((page) async {
      pages.add(page);
      return (items: ['item $page'], hasNextPage: page < 3);
    });
    for (var i = 0; i < 6; i++) {
      await pumpEventQueue();
      await loader.loadNext();
    }

    expect(pages, [1, 2, 3]);
    expect(loader.items, ['item 1', 'item 2', 'item 3']);
  });

  test('asking again while loading does not request a page twice', () async {
    var reads = 0;
    final loader = create((page) async {
      reads++;
      return (items: ['item $page'], hasNextPage: true);
    });
    unawaited(loader.loadNext());
    unawaited(loader.loadNext());
    await pumpEventQueue();

    expect(reads, 1);
  });

  test('items repeated on a later page appear once', () async {
    final loader = create((page) async => (items: ['a', 'page $page'], hasNextPage: true));
    await pumpEventQueue();
    await loader.loadNext();

    expect(loader.items, ['a', 'page 1', 'page 2']);
  });

  test('a failed page keeps earlier items and can be retried', () async {
    var fails = false;
    final loader = create((page) async {
      if (fails) throw StateError('down');
      return (items: ['item $page'], hasNextPage: true);
    });
    await pumpEventQueue();
    fails = true;
    await loader.loadNext();
    expect(loader.error, isA<StateError>());
    expect(loader.items, ['item 1']);

    fails = false;
    await loader.loadNext();
    expect(loader.error, isNull);
    expect(loader.items, ['item 1', 'item 2']);
  });

  test('an answer after disposal is ignored', () async {
    final answer = Completer<LoadedPage<String>>();
    final loader = create((_) => answer.future);
    loader.dispose();
    answer.complete((items: ['late'], hasNextPage: false));

    await expectLater(pumpEventQueue(), completes);
  });
}
