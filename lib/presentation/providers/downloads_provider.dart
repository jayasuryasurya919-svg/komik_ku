import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/downloads_store.dart';
import 'manga_provider.dart';

final downloadsStoreProvider = Provider<DownloadsStore>(
  (ref) => throw UnimplementedError('DownloadsStore not overridden'),
);

enum DownloadState { none, downloading, done }

/// Tracks download state per chapter id so the UI can show progress buttons.
final downloadsStateProvider =
    NotifierProvider<DownloadsStateNotifier, Map<String, DownloadState>>(
  DownloadsStateNotifier.new,
);

class DownloadsStateNotifier extends Notifier<Map<String, DownloadState>> {
  @override
  Map<String, DownloadState> build() {
    final store = ref.watch(downloadsStoreProvider);
    final result = <String, DownloadState>{};
    for (final key in store.downloadedKeys()) {
      result[key] = DownloadState.done;
    }
    return result;
  }

  bool isDone(String chapterId) => state[chapterId] == DownloadState.done;

  Future<bool> downloadChapter({
    required String mangaId,
    required String mangaTitle,
    required String chapterId,
    required String chapterTitle,
    required Future<List<String>> Function() fetchImages,
  }) async {
    final store = ref.read(downloadsStoreProvider);
    if (store.isDownloaded(chapterId)) return true;
    if (state[chapterId] == DownloadState.downloading) return false;

    state = {...state, chapterId: DownloadState.downloading};
    try {
      final urls = await fetchImages();
      final repo = ref.read(mangaRepositoryProvider);
      final pages = <Uint8List>[];
      for (final url in urls) {
        pages.add(await repo.fetchImageBytes(url));
      }
      store.save(DownloadRecord(
        mangaId: mangaId,
        mangaTitle: mangaTitle,
        chapterId: chapterId,
        chapterTitle: chapterTitle,
        pages: pages,
        downloadedAt: DateTime.now().millisecondsSinceEpoch,
      ));
      state = {...state, chapterId: DownloadState.done};
      return true;
    } catch (_) {
      state = {...state}..remove(chapterId);
      return false;
    }
  }

  Future<bool> removeDownload(String chapterId) async {
    final store = ref.read(downloadsStoreProvider);
    if (!store.isDownloaded(chapterId)) return false;
    store.remove(chapterId);
    state = {...state}..remove(chapterId);
    return true;
  }
}
