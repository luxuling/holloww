import 'dart:async';

import 'package:material_ui/material_ui.dart';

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
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: TextField(
      controller: _text,
      textInputAction: TextInputAction.search,
      onChanged: _onChanged,
      onSubmitted: (_) => _report(),
      maxLength: 100,
      decoration: InputDecoration(
        hintText: widget.hint,
        counterText: '',
        prefixIcon: const Icon(Icons.search),
        border: const OutlineInputBorder(),
        suffixIcon: ListenableBuilder(
          listenable: _text,
          builder: (context, _) => _text.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(tooltip: 'Clear search', icon: const Icon(Icons.close), onPressed: _clear),
        ),
      ),
    ),
  );
}
