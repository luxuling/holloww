import 'dart:convert';

import '../models/content.dart';
import 'api_client.dart';

class ContentService {
  ContentService(this._api);

  final ApiClient _api;

  List<Source>? _sources;

  Future<List<Source>> getSources() async => _sources ??= parseList(await _get(['sources']), Source.fromJson);

  Future<MangaPage> list(String sourceId, MangaSort sort, int page) async => MangaPage.fromJson(
    await _get(['sources', sourceId, 'manga'], {'sort': sort.name, 'page': '$page'}) as Json,
  );

  Future<MangaPage> search(String sourceId, String query, int page) async =>
      MangaPage.fromJson(await _get(['sources', sourceId, 'search'], {'q': query, 'page': '$page'}) as Json);

  Future<MangaDetails> getDetails(String sourceId, String mangaKey) async =>
      MangaDetails.fromJson(await _get(['sources', sourceId, 'manga', mangaKey]) as Json);

  Future<List<Chapter>> getChapters(String sourceId, String mangaKey) async =>
      parseList(await _get(['sources', sourceId, 'manga', mangaKey, 'chapters']), Chapter.fromJson);

  Future<List<String>> getPageUrls(String sourceId, String mangaKey, String chapterKey) async =>
      (await _get(['sources', sourceId, 'manga', mangaKey, 'chapters', chapterKey, 'pages']) as List<Object?>)
          .cast<String>();

  Future<Object?> _get(List<String> segments, [Map<String, String>? query]) async {
    final uri = Uri(pathSegments: ['', ...segments], queryParameters: query);
    final response = await _api.get('$uri');

    return jsonDecode(utf8.decode(response.bodyBytes));
  }
}
