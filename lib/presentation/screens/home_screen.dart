import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/manga_model.dart';
import '../../data/models/read_history.dart';
import '../providers/history_provider.dart';
import '../providers/manga_provider.dart';
import '../widgets/cover_image.dart';
import '../widgets/paginated_manga_grid.dart';
import 'detail_screen.dart';
import 'favorites_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          _MangaTabs(),
          SearchScreen(),
          FavoritesScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) =>
            setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Cari',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favorit',
          ),
        ],
      ),
    );
  }
}

class _MangaTabs extends ConsumerWidget {
  const _MangaTabs();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    // "Lanjutkan Baca" should show each manga once (its most recent
    // chapter), not one entry per chapter ever read - the full per-chapter
    // history still lives in the Riwayat tab. `history` is already sorted
    // newest-first, so keeping the first occurrence per mangaId is enough.
    final seenMangaIds = <String>{};
    final continueReading = [
      for (final entry in history)
        if (seenMangaIds.add(entry.mangaId)) entry,
    ];
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Komik Ku'),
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
              Tab(text: 'Populer'),
              Tab(text: 'Terbaru'),
            ],
          ),
        ),
        body: Column(
          children: [
            if (continueReading.isNotEmpty)
              _ContinueReading(history: continueReading.take(10).toList()),
            Expanded(
              child: TabBarView(
                children: [
                  _MangaGrid(provider: popularMangaProvider),
                  _MangaGrid(provider: latestMangaProvider),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueReading extends ConsumerWidget {
  final List<ReadHistory> history;
  const _ContinueReading({required this.history});

  void _openDetail(BuildContext context, ReadHistory entry) {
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
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 228,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
            child: Text(
              'Lanjutkan Baca',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: history.length,
              itemBuilder: (context, index) {
                final entry = history[index];
                return SizedBox(
                  width: 110,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: InkWell(
                      onTap: () => _openDetail(context, entry),
                      borderRadius: BorderRadius.circular(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CoverImage(
                              imageUrl: entry.coverUrl,
                              height: 130,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            entry.mangaTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            entry.chapterTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MangaGrid<T extends AsyncNotifier<List<MangaModel>>>
    extends ConsumerWidget {
  final AsyncNotifierProvider<T, List<MangaModel>> provider;

  const _MangaGrid({required this.provider});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    if (notifier is! PagedMangaList) {
      throw StateError('Notifier must implement PagedMangaList');
    }
    final paged = notifier as PagedMangaList;
    return PaginatedMangaGrid(
      async: async,
      hasMore: paged.hasMore,
      isLoadingMore: paged.loadingMore,
      onRefresh: paged.refresh,
      onLoadMore: paged.loadMore,
      onTap: (manga) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => DetailScreen(manga: manga)),
        );
      },
    );
  }
}