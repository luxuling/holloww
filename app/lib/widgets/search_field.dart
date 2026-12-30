import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_icon.dart';

OutlineInputBorder _border(BorderSide side) =>
    OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(26)), borderSide: side);

class SearchField extends StatefulWidget {
  const SearchField({required this.hint, required this.onChanged, this.delay = Duration.zero, super.key});

  final String hint;
  final ValueChanged<String> onChanged;
  final Duration delay;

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
  }

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: TextField(
      controller: _text,
      textInputAction: TextInputAction.search,
      onChanged: _onChanged,
      onSubmitted: (_) => _report(),
      maxLength: 100,
      decoration: InputDecoration(
        hintText: widget.hint,
        counterText: '',
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 18, right: 12),
          child: AppIcon(AppIcons.search, size: 22),
        ),
        prefixIconConstraints: const BoxConstraints(),
        enabledBorder: _border(BorderSide.none),
        focusedBorder: _border(const BorderSide(color: AppColors.white, width: 1.6)),
        suffixIcon: ListenableBuilder(
          listenable: _text,
          builder: (context, _) => _text.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const AppIcon(AppIcons.clear, size: 22),
                  onPressed: _clear,
                ),
        ),
      ),
    ),
  );
}
