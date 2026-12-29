typedef Json = Map<String, Object?>;

enum MangaSort {
  popular('Popular'),
  latest('Latest');

  const MangaSort(this.label);

  final String label;
}

enum MangaStatus {
  ongoing('Ongoing'),
  completed('Completed'),
  hiatus('On hiatus'),
  unknown(null);

  const MangaStatus(this.label);

  final String? label;
}

class Source {
  const Source({required this.id, required this.name});

  factory Source.fromJson(Json json) => Source(id: json['id']! as String, name: json['name']! as String);

  final String id;
  final String name;
}

class MangaSummary {
  const MangaSummary({required this.key, required this.title, required this.coverUrl});

  factory MangaSummary.fromJson(Json json) => MangaSummary(
    key: json['key']! as String,
    title: json['title']! as String,
    coverUrl: json['coverUrl'] as String?,
  );

  final String key;
  final String title;
  final String? coverUrl;
}

class MangaPage {
  const MangaPage({required this.items, required this.hasNextPage});

  factory MangaPage.fromJson(Json json) => MangaPage(
    items: parseList(json['items'], MangaSummary.fromJson),
    hasNextPage: json['hasNextPage']! as bool,
  );

  final List<MangaSummary> items;
  final bool hasNextPage;
}

class MangaDetails {
  const MangaDetails({
    required this.title,
    required this.coverUrl,
    required this.description,
    required this.status,
    required this.genres,
  });

  factory MangaDetails.fromJson(Json json) => MangaDetails(
    title: json['title']! as String,
    coverUrl: json['coverUrl'] as String?,
    description: json['description']! as String,
    status: MangaStatus.values.asNameMap()[json['status']] ?? MangaStatus.unknown,
    genres: (json['genres']! as List<Object?>).cast<String>(),
  );

  final String title;
  final String? coverUrl;
  final String description;
  final MangaStatus status;
  final List<String> genres;
}

class Chapter {
  const Chapter({required this.key, required this.name, required this.number, required this.publishedAt});

  factory Chapter.fromJson(Json json) => Chapter(
    key: json['key']! as String,
    name: json['name']! as String,
    number: (json['number']! as num).toDouble(),
    publishedAt: switch (json['publishedAt']) {
      final int milliseconds => DateTime.fromMillisecondsSinceEpoch(milliseconds),
      _ => null,
    },
  );

  final String key;
  final String name;
  final double number;
  final DateTime? publishedAt;
}

List<T> parseList<T>(Object? json, T Function(Json) parse) => [
  for (final item in json! as List<Object?>) parse(item! as Json),
];
