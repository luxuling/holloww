import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/services/cover_art.dart';

Uint8List grays(Iterable<int> values) => Uint8List.fromList([
  for (final value in values) ...[value, value, value, 255],
]);

String characters(Uint8List shades) => [for (final shade in shades) artCharacters[shade]].join();

void main() {
  test('brightness becomes characters, from a space to @', () {
    expect(characters(findShades(grays([for (var i = 0; i < 10; i++) i * 28]))), ' .:-=+*#%@');
  });

  test('a pale cover still uses every character', () {
    expect(characters(findShades(grays([200, 210, 220, 230]))), ' -*@');
  });

  test('a cover of one color has no art', () {
    expect(findShades(grays(List.filled(100, 90))), everyElement(0));
  });

  test('the crop starts near the top and is centered', () {
    const width = artColumns + 10;
    const height = artRows + 100;
    final cropped = cropPixels(
      grays([for (var i = 0; i < width * height; i++) i ~/ width]),
      width: width,
      height: height,
    );

    expect(cropped.length, artColumns * artRows * 4);
    expect(cropped.first, 15);
    expect(cropped[cropped.length - 4], 15 + artRows - 1);
  });

  testWidgets('a file that is not an image is reported, not drawn', (tester) async {
    await tester.runAsync(() async {
      expect(() => CoverArt.instance.draw(Uint8List.fromList([1, 2, 3])), throwsException);
      final image = await CoverArt.instance.draw(await File('assets/sources/kiryuu.webp').readAsBytes());
      expect((image.width, image.height), (824, 624));
      image.dispose();
    });
  });
}
