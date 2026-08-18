import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';
import '../../data/models/chapter_model.dart';
import '../../data/models/genre_tag.dart';
import '../../data/models/manga_model.dart';
import '../../data/repositories/manga_repository.dart';

final dioClientProvider = Provider<DioClient>((ref) {
  return DioClient();
});

final mangaRepositoryProvider = Provider<MangaRepository>((ref) {
  return MangaRepository(dioClient: ref.watch(dioClientProvider));
});

final popularMangaProvider = FutureProvider<List<MangaModel>>((ref) async {
  return ref.watch(mangaRepositoryProvider).getPopularManga();
});

final latestMangaProvider = FutureProvider<List<MangaModel>>((ref) async {
  return ref.watch(mangaRepositoryProvider).getLatestManga();
});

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

final genreTagsProvider = FutureProvider<List<GenreTag>>((ref) async {
  return ref.watch(mangaRepositoryProvider).getGenreTags();
});

final searchQueryProvider = StateProvider<String>((ref) => '');
final selectedGenresProvider = StateProvider<List<String>>((ref) => []);
final searchStatusProvider = StateProvider<String?>((ref) => null);

final searchResultsProvider = FutureProvider<List<MangaModel>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  final genres = ref.watch(selectedGenresProvider);
  final status = ref.watch(searchStatusProvider);
  return ref.watch(mangaRepositoryProvider).searchManga(
        query: query,
        genres: genres,
        status: status,
      );
});