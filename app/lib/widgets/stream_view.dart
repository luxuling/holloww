import 'package:material_ui/material_ui.dart';

import 'message_view.dart';
import 'pattern_art.dart';

class StreamView<T> extends StatefulWidget {
  const StreamView({required this.watch, required this.empty, required this.builder, super.key});

  final Stream<List<T>> Function() watch;
  final MessageView empty;
  final Widget Function(BuildContext context, List<T> items) builder;

  @override
  State<StreamView<T>> createState() => _StreamViewState<T>();
}

class _StreamViewState<T> extends State<StreamView<T>> {
  late final Stream<List<T>> _items = widget.watch();

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _items,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return MessageView(
          pattern: Pattern.star,
          title: "Couldn't read your saved data",
          message: '${snapshot.error}',
        );
      }

      final items = snapshot.data;
      if (items == null) return const Center(child: CircularProgressIndicator());

      return items.isEmpty ? widget.empty : widget.builder(context, items);
    },
  );
}
