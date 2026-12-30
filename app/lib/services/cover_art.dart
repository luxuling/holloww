import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import 'cover_cache.dart';

const artColumns = 171;
const artRows = 78;
const artAspectRatio = 412 / 312;

// From dark to bright. The sheet of drawn characters has all but the space.
const artCharacters = ' .:-=+*#%@';
const _shades = [AppColors.line, AppColors.silver, AppColors.text];

const _glyphSize = ui.Size(15, 24);
const _cell = ui.Size(824 / artColumns, 8);
const _keptImages = 4;

// Turns covers into pictures made of characters. Each is drawn once into an image, so showing it costs no more
// than showing a photo.
class CoverArt {
  CoverArt._();

  static final instance = CoverArt._();

  final _images = <String, Future<ui.Image?>>{};
  late final Future<ui.Image> _glyphs = _loadGlyphs();

  // The caller owns the returned copy and disposes it.
  Future<ui.Image?> load(String url) async {
    final image = _images.remove(url) ?? _create(url);
    _images[url] = image;
    if (_images.length > _keptImages) _dispose(_images.remove(_images.keys.first)!);

    return (await image)?.clone();
  }

  Future<void> _dispose(Future<ui.Image?> image) async => (await image)?.dispose();

  // Art is decoration, so a cover that cannot be loaded or read only leaves it out.
  Future<ui.Image?> _create(String url) async {
    try {
      final file = await coverCache.getSingleFile(url);

      return await draw(await file.readAsBytes());
    } on Exception catch (error) {
      debugPrint('no art for $url: $error');
      _images.remove(url)?.ignore();
      return null;
    }
  }

  Future<ui.Image> draw(Uint8List cover) async => _draw(findShades(await _readPixels(cover)));

  // Characters are taller than wide, so the decoded cover is squeezed by the same amount.
  Future<Uint8List> _readPixels(Uint8List bytes) async {
    final descriptor = await ui.ImageDescriptor.encoded(await ui.ImmutableBuffer.fromUint8List(bytes));
    final scale = artAspectRatio * descriptor.height / descriptor.width;
    final rows = (artRows * scale).round();
    final columns = rows < artRows ? (artColumns * artRows / rows).round() : artColumns;
    final height = rows < artRows ? artRows : rows;

    final codec = await descriptor.instantiateCodec(targetWidth: columns, targetHeight: height);
    final image = (await codec.getNextFrame()).image;
    final data = (await image.toByteData())!.buffer.asUint8List();
    image.dispose();
    codec.dispose();
    descriptor.dispose();

    return cropPixels(data, width: columns, height: height);
  }

  Future<ui.Image> _draw(Uint8List shades) async {
    final glyphs = await _glyphs;
    final transforms = <double>[];
    final sources = <double>[];
    final colors = <int>[];
    final scale = _cell.height / _glyphSize.height;

    for (final (index, shade) in shades.indexed) {
      if (shade == 0) continue;

      final left = (shade - 1) * _glyphSize.width;
      transforms.addAll([scale, 0, index % artColumns * _cell.width, index ~/ artColumns * _cell.height]);
      sources.addAll([left, 0, left + _glyphSize.width, _glyphSize.height]);
      colors.add(_shades[(shade - 1) ~/ 3].toARGB32());
    }

    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRawAtlas(
      glyphs,
      Float32List.fromList(transforms),
      Float32List.fromList(sources),
      Int32List.fromList(colors),
      ui.BlendMode.modulate,
      null,
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage((_cell.width * artColumns).round(), (_cell.height * artRows).round());
    picture.dispose();

    return image;
  }

  Future<ui.Image> _loadGlyphs() async {
    final bytes = await rootBundle.load('assets/patterns/glyphs.png');
    final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());

    return (await codec.getNextFrame()).image;
  }
}

// Faces are mostly in the upper part of a cover, so the crop starts near the top.
Uint8List cropPixels(Uint8List pixels, {required int width, required int height}) {
  final left = (width - artColumns) ~/ 2;
  final top = (height - artRows) * 15 ~/ 100;
  final cropped = Uint8List(artColumns * artRows * 4);

  for (var row = 0; row < artRows; row++) {
    final start = ((top + row) * width + left) * 4;
    cropped.setRange(row * artColumns * 4, (row + 1) * artColumns * 4, pixels, start);
  }

  return cropped;
}

// For each RGBA pixel, the index in [artCharacters]. The darkest and brightest 2 % are cut off, so a pale or dark
// cover still uses every character.
Uint8List findShades(Uint8List pixels) {
  final light = Uint8List(pixels.length ~/ 4);
  final counts = Uint32List(256);
  for (var index = 0; index < light.length; index++) {
    final (red, green, blue) = (pixels[index * 4], pixels[index * 4 + 1], pixels[index * 4 + 2]);
    light[index] = (red * 299 + green * 587 + blue * 114) ~/ 1000;
    counts[light[index]]++;
  }

  final cut = light.length ~/ 50;
  final dark = _findLevel(counts, List.generate(256, (level) => level), cut);
  final bright = _findLevel(counts, List.generate(256, (level) => 255 - level), cut);
  if (bright <= dark) return Uint8List(light.length);

  final last = artCharacters.length - 1;
  return Uint8List.fromList([
    for (final value in light) ((value - dark) * last / (bright - dark)).round().clamp(0, last),
  ]);
}

int _findLevel(Uint32List counts, List<int> levels, int cut) {
  var seen = 0;

  return levels.firstWhere((level) => (seen += counts[level]) > cut);
}
