import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/downloads_store.dart';
import '../../data/models/chapter_model.dart';
import '../../data/models/manga_model.dart';
import '../../data/models/read_history.dart';
import '../providers/downloads_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/history_provider.dart';
import '../widgets/cover_image.dart';
import '../widgets/manga_card.dart';
import 'detail_screen.dart';
import 'reader_screen.dart';
import 'settings_screen.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Koleksi'),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Pengaturan',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Favorit'),
              Tab(text: 'Riwayat'),
              Tab(text: 'Unduhan'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _FavoritesTab(),
            _HistoryTab(),
            _DownloadsTab(),
          ],
        ),
      ),
    );
  }
}

class _FavoritesTab extends ConsumerWidget {
  const _FavoritesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);

    if (favorites.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_border, size: 64, color: Colors.grey),
            SizedBox(height: 12),
            Text('Belum ada manga favorit.'),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.52,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: favorites.length,
      itemBuilder: (context, index) {
        final manga = favorites[index];
        return MangaCard(
          manga: manga,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => DetailScreen(manga: manga)),
            );
          },
        );
      },
    );
  }
}

class _HistoryTab extends ConsumerWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);

    if (history.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history, size: 64, color: Colors.grey),
            SizedBox(height: 12),
            Text('Belum ada riwayat baca.'),
          ],
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                label: const Text('Hapus Semua'),
                onPressed: () => _confirmClearHistory(context, ref),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: history.length,
            itemBuilder: (context, index) => _HistoryTile(entry: history[index]),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmClearHistory(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus semua riwayat?'),
        content: const Text('Riwayat baca akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) {
      ref.read(historyProvider.notifier).clear();
    }
  }
}

class _HistoryTile extends ConsumerWidget {
  final ReadHistory entry;

  const _HistoryTile({required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CoverImage(
          imageUrl: entry.coverUrl,
          width: 44,
          height: 60,
          fit: BoxFit.cover,
        ),
      ),
      title: Text(
        entry.mangaTitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        entry.chapterTitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline),
        onPressed: () =>
            ref.read(historyProvider.notifier).remove(entry.chapterId),
      ),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => DetailScreen(
              manga: MangaModel(
                id: entry.mangaId,
                title: entry.mangaTitle,
                coverFileName: entry.coverFileName,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DownloadsTab extends ConsumerWidget {
  const _DownloadsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(downloadsStoreProvider);
    final downloads = store.getAll();

    if (downloads.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.download_for_offline_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 12),
            Text('Belum ada chapter yang diunduh.'),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: downloads.length,
      itemBuilder: (context, index) {
        final record = downloads[index];
        return _DownloadTile(record: record);
      },
    );
  }
}

class _DownloadTile extends ConsumerWidget {
  final DownloadRecord record;

  const _DownloadTile({required this.record});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: const Icon(Icons.menu_book_outlined),
      title: Text(
        record.mangaTitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        record.chapterTitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline),
        tooltip: 'Hapus unduhan',
        onPressed: () =>
            ref.read(downloadsStateProvider.notifier).removeDownload(record.chapterId),
      ),
      onTap: () {
        final chapter = ChapterModel(
          id: record.chapterId,
          title: record.chapterTitle,
          chapter: record.chapterTitle,
        );
        final manga = MangaModel(id: record.mangaId, title: record.mangaTitle);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ReaderScreen(
              manga: manga,
              chapters: [chapter],
              initialIndex: 0,
            ),
          ),
        );
      },
    );
  }
}
