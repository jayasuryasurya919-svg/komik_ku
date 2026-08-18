import 'dart:typed_data';

import 'package:dio/dio.dart';
import '../../core/network/dio_client.dart';
import '../models/chapter_model.dart';
import '../models/genre_tag.dart';
import '../models/manga_model.dart';

class MangaRepository {
  final DioClient dioClient;

  MangaRepository({required this.dioClient});

  Future<List<MangaModel>> getPopularManga({
    int limit = 20,
    int offset = 0,
  }) async {
    final response = await dioClient.dio.get(
      '/manga',
      queryParameters: {
        'order[followedCount]': 'desc',
        'limit': limit,
        'offset': offset,
        'includes[]': 'cover_art',
        'availableTranslatedLanguage[]': 'en',
        'contentRating[]': ['safe', 'suggestive'],
        'hasAvailableChapters': true,
      },
    );
    return _parseMangaList(response.data['data']);
  }

  Future<List<MangaModel>> getLatestManga({
    int limit = 20,
    int offset = 0,
  }) async {
    final response = await dioClient.dio.get(
      '/manga',
      queryParameters: {
        'order[latestUploadedChapter]': 'desc',
        'limit': limit,
        'offset': offset,
        'includes[]': 'cover_art',
        'availableTranslatedLanguage[]': 'en',
        'contentRating[]': ['safe', 'suggestive'],
        'hasAvailableChapters': true,
      },
    );
    return _parseMangaList(response.data['data']);
  }

  Future<List<MangaModel>> searchManga({
    String query = '',
    List<String> genres = const [],
    String? status,
    int limit = 30,
    int offset = 0,
  }) async {
    final params = <String, dynamic>{
      'limit': limit,
      'offset': offset,
      'includes[]': 'cover_art',
      'availableTranslatedLanguage[]': 'en',
      'contentRating[]': ['safe', 'suggestive'],
      'hasAvailableChapters': true,
      'order[followedCount]': 'desc',
    };
    if (query.trim().isNotEmpty) params['title'] = query.trim();
    if (genres.isNotEmpty) params['includedTags[]'] = genres;
    if (status != null) params['status'] = status;

    final response = await dioClient.dio.get('/manga', queryParameters: params);
    return _parseMangaList(response.data['data']);
  }

  Future<MangaModel> getMangaDetail(String id) async {
    final response = await dioClient.dio.get(
      '/manga/$id',
      queryParameters: {'includes[]': 'cover_art,author,artist'},
    );
    return MangaModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<List<ChapterModel>> getChapters(String mangaId) async {
    final response = await dioClient.dio.get(
      '/manga/$mangaId/feed',
      queryParameters: {
        'translatedLanguage[]': 'en',
        'order[volume]': 'asc',
        'order[chapter]': 'asc',
        'limit': 500,
        'includes[]': 'scanlation_group',
        'contentRating[]': ['safe', 'suggestive'],
      },
    );
    final data = response.data['data'] as List;
    final seen = <String>{};
    final result = <ChapterModel>[];
    for (final raw in data) {
      final chapter =
          ChapterModel.fromJson(raw as Map<String, dynamic>);
      // Chapters hosted externally (externalUrl set) have no image data on
      // MangaDex - the app cannot render them, so hide them from the list.
      if (chapter.externalUrl != null) continue;
      final key = chapter.chapter ?? chapter.id;
      if (seen.add(key)) result.add(chapter);
    }
    return result;
  }

  Future<List<String>> getChapterImages(String chapterId) async {
    final response = await dioClient.dio.get('/at-home/server/$chapterId');
    final baseUrl = response.data['baseUrl'] as String;
    final hash = response.data['chapter']['hash'] as String;
    final data = response.data['chapter']['data'] as List;
    return data
        .map((fileName) => '$baseUrl/data/$hash/$fileName')
        .toList();
  }

  Future<Uint8List> fetchImageBytes(String url) async {
    final response = await dioClient.dio.get<List<int>>(
      url,
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const []);
  }

  Future<List<GenreTag>> getGenreTags() async {
    final response = await dioClient.dio.get('/manga/tag');
    final data = response.data['data'] as List;
    final tags = <GenreTag>[];
    for (final item in data) {
      final map = item as Map?;
      final attributes = map?['attributes'] as Map<String, dynamic>? ?? {};
      if (attributes['group'] != 'genre') continue;
      final nameMap = attributes['name'] as Map<String, dynamic>? ?? {};
      final name = nameMap.values.isNotEmpty
          ? nameMap.values.first.toString()
          : '';
      if (name.isEmpty) continue;
      tags.add(GenreTag(id: map?['id'] as String, name: name));
    }
    return tags;
  }

  List<MangaModel> _parseMangaList(dynamic data) {
    final list = data as List;
    return list
        .map((json) => MangaModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}