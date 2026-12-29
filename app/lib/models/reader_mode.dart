enum ReaderMode {
  strip('Long strip'),
  leftToRight('Left to right'),
  rightToLeft('Right to left');

  const ReaderMode(this.label);

  final String label;
}
