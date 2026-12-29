import 'package:material_ui/material_ui.dart';

import 'message_view.dart';

class StreamList<T> extends StatefulWidget {
  const StreamList({required this.watch, required this.empty, required this.itemBuilder, super.key});

  final Stream<List<T>> Function() watch;
  final MessageView empty;
  final Widget Function(T item) itemBuilder;

  @override
  State<StreamList<T>> createState() => _StreamListState<T>();
}

class _StreamListState<T> extends State<StreamList<T>> {
  late final Stream<List<T>> _items = widget.watch();

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _items,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return MessageView(
          icon: Icons.error_outline,
          title: "Couldn't read your saved data",
          message: '${snapshot.error}',
        );
      }

      final items = snapshot.data;
      if (items == null) return const Center(child: CircularProgressIndicator());
      if (items.isEmpty) return widget.empty;

      return ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) => widget.itemBuilder(items[index]),
      );
    },
  );
}
