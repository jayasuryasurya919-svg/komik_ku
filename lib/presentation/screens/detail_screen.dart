import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../data/models/chapter_model.dart';
import '../../data/models/manga_model.dart';
import '../providers/downloads_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/manga_provider.dart';
import '../widgets/cover_image.dart';
import 'reader_screen.dart';

class DetailScreen extends ConsumerWidget {
  final MangaModel manga;

  const DetailScreen({super.key, required this.manga});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoritesProvider.select((f) => f.any((m) => m.id == manga.id)),
    );
    final detailAsync = ref.watch(mangaDetailProvider(manga.id));
    final chaptersAsync = ref.watch(chaptersProvider(manga.id));

    final detail = detailAsync.maybeWhen(
      data: (m) => m,
      orElse: () => manga,
    );

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: CoverImage(imageUrl: detail.coverUrl),
            ),
            actions: [
              IconButton(
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? Colors.red : Colors.white,
                ),
                tooltip: 'Favorit',
                onPressed: () =>
                    ref.read(favoritesProvider.notifier).toggle(detail),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    detail.title,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _InfoChip(
                        icon: Icons.person_outline,
                        label: detail.author ?? 'Unknown',
                      ),
                      _StatusChip(status: detail.status),
                    ],
                  ),
                  if (detail.genres.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: detail.genres
                          .map((g) => Chip(
                                label: Text(g),
                                visualDensity: VisualDensity.compact,
                              ))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    'Sinopsis',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    detail.description ?? 'Tidak ada deskripsi.',
                    style: const TextStyle(height: 1.4),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                'Daftar Chapter',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          chaptersAsync.when(
            data: (chapters) => chapters.isEmpty
                ? const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('Belum ada chapter.')),
                    ),
                  )
                : SliverList.builder(
                    itemCount: chapters.length,
                    itemBuilder: (context, index) {
                      final chapter = chapters[index];
                      return ListTile(
                        leading: const Icon(Icons.menu_book_outlined),
                        title: Text(chapter.displayTitle),
                        subtitle: chapter.publishedAt != null
                            ? Text(DateFormat.yMMMd().format(chapter.publishedAt!))
                            : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _DownloadButton(
                              manga: detail,
                              chapter: chapter,
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ReaderScreen(
                                manga: detail,
                                chapters: chapters,
                                initialIndex: index,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
            loading: () => const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (error, _) => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Center(child: Text('Gagal memuat chapter: $error')),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadButton extends ConsumerWidget {
  final MangaModel manga;
  final ChapterModel chapter;

  const _DownloadButton({required this.manga, required this.chapter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(
      downloadsStateProvider.select((m) => m[chapter.id]),
    );

    Future<void> onDownload() async {
      final messenger = ScaffoldMessenger.of(context);
      final notifier = ref.read(downloadsStateProvider.notifier);
      final ok = await notifier.downloadChapter(
        mangaId: manga.id,
        mangaTitle: manga.title,
        chapterId: chapter.id,
        chapterTitle: chapter.displayTitle,
        fetchImages: () =>
            ref.read(mangaRepositoryProvider).getChapterImages(chapter.id),
      );
      messenger.showSnackBar(
        SnackBar(content: Text(ok ? 'Chapter diunduh.' : 'Gagal mengunduh.')),
      );
    }

    return switch (state) {
      DownloadState.downloading => const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      DownloadState.done => IconButton(
          icon: const Icon(Icons.download_done, color: Colors.green),
          tooltip: 'Hapus unduhan',
          onPressed: () =>
              ref.read(downloadsStateProvider.notifier).removeDownload(chapter.id),
        ),
      _ => IconButton(
          icon: const Icon(Icons.download_outlined),
          tooltip: 'Unduh untuk offline',
          onPressed: onDownload,
        ),
    };
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.secondaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'ongoing' => ('Ongoing', Colors.green),
      'completed' => ('Completed', Colors.blue),
      'hiatus' => ('Hiatus', Colors.orange),
      'cancelled' => ('Cancelled', Colors.red),
      _ => (status.capitalize(), Colors.grey),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 10, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

extension on String {
  String capitalize() =>
      isEmpty ? this : this[0].toUpperCase() + substring(1);
}