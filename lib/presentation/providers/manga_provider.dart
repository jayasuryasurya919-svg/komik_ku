import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';
import '../../data/models/chapter_model.dart';
import '../../data/models/genre_tag.dart';
import '../../data/models/manga_model.dart';
import '../../data/repositories/manga_repository.dart';
import 'downloads_provider.dart';

final dioClientProvider = Provider<DioClient>((ref) {
  return DioClient();
});

final mangaRepositoryProvider = Provider<MangaRepository>((ref) {
  return MangaRepository(dioClient: ref.watch(dioClientProvider));
});

const int _mangaPageSize = 20;

/// Common pagination surface shared by the manga list notifiers so widgets
/// can treat Populer/Terbaru/Search uniformly.
abstract interface class PagedMangaList {
  bool get hasMore;
  bool get loadingMore;
  Future<void> loadMore();
  Future<void> refresh();
}

final popularMangaProvider =
    AsyncNotifierProvider<PopularMangaNotifier, List<MangaModel>>(
  PopularMangaNotifier.new,
);

class PopularMangaNotifier extends AsyncNotifier<List<MangaModel>>
    implements PagedMangaList {
  bool _hasMore = true;
  bool _loadingMore = false;

  @override
  Future<List<MangaModel>> build() {
    _hasMore = true;
    _loadingMore = false;
    return _fetch(0);
  }

  Future<List<MangaModel>> _fetch(int offset) {
    return ref
        .read(mangaRepositoryProvider)
        .getPopularManga(limit: _mangaPageSize, offset: offset);
  }

  @override
  bool get hasMore => _hasMore;
  @override
  bool get loadingMore => _loadingMore;

  @override
  Future<void> loadMore() async {
    if (_loadingMore || !_hasMore || state.isLoading) return;
    _loadingMore = true;
    final current = state.value ?? [];
    try {
      final next = await _fetch(current.length);
      if (next.isEmpty) {
        _hasMore = false;
      } else {
        state = AsyncData([...current, ...next]);
      }
    } catch (_) {
      _hasMore = false;
    } finally {
      _loadingMore = false;
    }
  }

  @override
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(0));
  }
}

final latestMangaProvider =
    AsyncNotifierProvider<LatestMangaNotifier, List<MangaModel>>(
  LatestMangaNotifier.new,
);

class LatestMangaNotifier extends AsyncNotifier<List<MangaModel>>
    implements PagedMangaList {
  bool _hasMore = true;
  bool _loadingMore = false;

  @override
  Future<List<MangaModel>> build() {
    _hasMore = true;
    _loadingMore = false;
    return _fetch(0);
  }

  Future<List<MangaModel>> _fetch(int offset) {
    return ref
        .read(mangaRepositoryProvider)
        .getLatestManga(limit: _mangaPageSize, offset: offset);
  }

  @override
  bool get hasMore => _hasMore;
  @override
  bool get loadingMore => _loadingMore;

  @override
  Future<void> loadMore() async {
    if (_loadingMore || !_hasMore || state.isLoading) return;
    _loadingMore = true;
    final current = state.value ?? [];
    try {
      final next = await _fetch(current.length);
      if (next.isEmpty) {
        _hasMore = false;
      } else {
        state = AsyncData([...current, ...next]);
      }
    } catch (_) {
      _hasMore = false;
    } finally {
      _loadingMore = false;
    }
  }

  @override
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(0));
  }
}

final mangaDetailProvider =
    FutureProvider.family<MangaModel, String>((ref, id) async {
  return ref.watch(mangaRepositoryProvider).getMangaDetail(id);
});

final chaptersProvider =
    FutureProvider.family<List<ChapterModel>, String>((ref, mangaId) async {
  return ref.watch(mangaRepositoryProvider).getChapters(mangaId);
});

final chapterImagesProvider =
    FutureProvider.family<List<String>, String>((ref, chapterId) async {
  return ref.watch(mangaRepositoryProvider).getChapterImages(chapterId);
});

/// The pages of a chapter: either locally downloaded bytes (offline) or the
/// remote CDN image URLs.
class ChapterPages {
  final List<String>? urls;
  final List<Uint8List>? bytes;

  const ChapterPages.urls(List<String> this.urls) : bytes = null;
  const ChapterPages.bytes(List<Uint8List> this.bytes) : urls = null;

  bool get isOffline => bytes != null;
  int get length => urls?.length ?? bytes?.length ?? 0;
}

final chapterPagesProvider =
    FutureProvider.family<ChapterPages, String>((ref, chapterId) async {
  final downloads = ref.watch(downloadsStoreProvider);
  final record = downloads.get(chapterId);
  if (record != null && record.pages.isNotEmpty) {
    return ChapterPages.bytes(record.pages);
  }
  final urls = await ref.watch(mangaRepositoryProvider).getChapterImages(chapterId);
  return ChapterPages.urls(urls);
});

final genreTagsProvider = FutureProvider<List<GenreTag>>((ref) async {
  return ref.watch(mangaRepositoryProvider).getGenreTags();
});

final searchQueryProvider = StateProvider<String>((ref) => '');
final selectedGenresProvider = StateProvider<List<String>>((ref) => []);
final searchStatusProvider = StateProvider<String?>((ref) => null);

final searchResultsProvider =
    AsyncNotifierProvider<SearchResultsNotifier, List<MangaModel>>(
  SearchResultsNotifier.new,
);

class SearchResultsNotifier extends AsyncNotifier<List<MangaModel>>
    implements PagedMangaList {
  bool _hasMore = true;
  bool _loadingMore = false;

  bool get _isSearching {
    final query = ref.read(searchQueryProvider);
    final genres = ref.read(selectedGenresProvider);
    final status = ref.read(searchStatusProvider);
    return query.trim().isNotEmpty || genres.isNotEmpty || status != null;
  }

  @override
  Future<List<MangaModel>> build() {
    _hasMore = true;
    _loadingMore = false;
    if (!_isSearching) return Future.value(const []);
    final query = ref.watch(searchQueryProvider);
    final genres = ref.watch(selectedGenresProvider);
    final status = ref.watch(searchStatusProvider);
    return _fetch(query, genres, status, 0);
  }

  Future<List<MangaModel>> _fetch(
    String query,
    List<String> genres,
    String? status,
    int offset,
  ) {
    return ref
        .read(mangaRepositoryProvider)
        .searchManga(query: query, genres: genres, status: status, offset: offset);
  }

  @override
  bool get hasMore => _hasMore;
  @override
  bool get loadingMore => _loadingMore;
  bool get isSearching => _isSearching;

  @override
  Future<void> loadMore() async {
    if (_loadingMore || !_hasMore || state.isLoading) return;
    _loadingMore = true;
    final current = state.value ?? [];
    final query = ref.read(searchQueryProvider);
    final genres = ref.read(selectedGenresProvider);
    final status = ref.read(searchStatusProvider);
    try {
      final next = await _fetch(query, genres, status, current.length);
      if (next.isEmpty) {
        _hasMore = false;
      } else {
        state = AsyncData([...current, ...next]);
      }
    } catch (_) {
      _hasMore = false;
    } finally {
      _loadingMore = false;
    }
  }

  @override
  Future<void> refresh() async {
    if (!_isSearching) {
      state = const AsyncData([]);
      return;
    }
    state = const AsyncLoading();
    final query = ref.read(searchQueryProvider);
    final genres = ref.read(selectedGenresProvider);
    final status = ref.read(searchStatusProvider);
    state = await AsyncValue.guard(() => _fetch(query, genres, status, 0));
  }
}