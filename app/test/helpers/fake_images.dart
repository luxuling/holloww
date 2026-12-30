import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/services/page_images.dart';

class FakePageImages implements PageImages {
  FakePageImages._(this._image);

  static Future<FakePageImages> create(WidgetTester tester, {int width = 100, int height = 150}) async {
    final image = await tester.runAsync(() => createTestImage(width: width, height: height));

    return FakePageImages._(image!);
  }

  final ui.Image _image;
  final broken = <String>{};
  final preloaded = <String>[];
  // Images wait for it, as on a slow connection.
  Completer<void>? gate;

  @override
  ImageProvider provide(String url) => _FakeImage(this, url);

  @override
  Future<void> preload(String url) async => preloaded.add(url);
}

class _FakeImage extends ImageProvider<_FakeImage> {
  _FakeImage(this.images, this.url);

  final FakePageImages images;
  final String url;

  @override
  Future<_FakeImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_FakeImage key, ImageDecoderCallback decode) => OneFrameImageStreamCompleter(
    images.broken.contains(url) ? Future.error(StateError('broken')) : _load(),
    informationCollector: null,
  );

  Future<ImageInfo> _load() async {
    await images.gate?.future;

    return ImageInfo(image: images._image.clone());
  }

  @override
  bool operator ==(Object other) => other is _FakeImage && other.url == url && other.images == images;

  @override
  int get hashCode => url.hashCode;
}
