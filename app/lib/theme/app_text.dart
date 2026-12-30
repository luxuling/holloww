import 'package:flutter/painting.dart';

const _family = 'Figtree';

// The names match the text styles in the design file.
abstract final class AppText {
  static const label = TextStyle(
    fontFamily: _family,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
  static const tile = TextStyle(
    fontFamily: _family,
    fontSize: 13,
    height: 17 / 13,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );
  static const chip = TextStyle(
    fontFamily: _family,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );
  static const body = TextStyle(
    fontFamily: _family,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );
  static const row = TextStyle(
    fontFamily: _family,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
  static const tab = TextStyle(
    fontFamily: _family,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
  static const title = TextStyle(
    fontFamily: _family,
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
  static const intro = TextStyle(
    fontFamily: _family,
    fontSize: 18,
    height: 26 / 18,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );
  static const display = TextStyle(
    fontFamily: _family,
    fontSize: 28,
    height: 32 / 28,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );
  static const h1 = TextStyle(
    fontFamily: _family,
    fontSize: 30,
    height: 36 / 30,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
}
