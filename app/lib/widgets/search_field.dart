import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_icon.dart';

class SearchField extends StatefulWidget {
  const SearchField({
    required this.hint,
    required this.onChanged,
    this.delay = Duration.zero,
    this.height = 52,
    super.key,
  }) : onClose = null;

  // Opened from a button, so it takes the focus and can be closed again.
  const SearchField.open({
    required this.hint,
    required this.onChanged,
    required this.height,
    this.onClose,
    super.key,
  }) : delay = Duration.zero;

  final String hint;
  final ValueChanged<String> onChanged;
  final Duration delay;
  final double height;
  final VoidCallback? onClose;

  bool get _isOpened => delay == Duration.zero;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final _text = TextEditingController();
  String _reported = '';
  Timer? _timer;

  void _report() {
    _timer?.cancel();
    final query = _text.text.trim();
    if (query == _reported) return;

    _reported = query;
    widget.onChanged(query);
  }

  void _onChanged(String text) {
    _timer?.cancel();
    text.isEmpty || widget.delay == Duration.zero ? _report() : _timer = Timer(widget.delay, _report);
  }

  void _clear() {
    _text.clear();
    _report();
    widget.onClose?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    autofocus: widget._isOpened,
    textInputAction: TextInputAction.search,
    onChanged: _onChanged,
    onSubmitted: (_) => _report(),
    maxLength: 100,
    decoration: InputDecoration(
      hintText: widget.hint,
      counterText: '',
      fillColor: widget.onClose == null ? AppColors.card : AppColors.well,
      isDense: true,
      contentPadding: EdgeInsets.fromLTRB(16, (widget.height - 20) / 2, 0, (widget.height - 20) / 2),
      prefixIcon: widget._isOpened
          ? null
          : const Padding(
              padding: EdgeInsets.only(left: 18, right: 12),
              child: AppIcon(AppIcons.search, size: 22),
            ),
      prefixIconConstraints: const BoxConstraints(),
      suffixIconConstraints: BoxConstraints.tightFor(width: 44, height: widget.height),
      enabledBorder: _border(BorderSide.none),
      focusedBorder: _border(const BorderSide(color: AppColors.white, width: 1.6)),
      suffixIcon: ListenableBuilder(
        listenable: _text,
        builder: (context, _) => _text.text.isEmpty && widget.onClose == null
            ? const SizedBox.shrink()
            : IconButton(
                tooltip: widget.onClose == null ? 'Clear search' : 'Close search',
                style: IconButton.styleFrom(minimumSize: Size.zero, padding: EdgeInsets.zero),
                icon: const AppIcon(AppIcons.clear, size: 22),
                onPressed: _clear,
              ),
      ),
    ),
  );

  OutlineInputBorder _border(BorderSide side) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(widget.height / 2), borderSide: side);
}
