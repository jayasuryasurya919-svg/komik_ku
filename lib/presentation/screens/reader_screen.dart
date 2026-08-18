import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/chapter_model.dart';
import '../../data/models/manga_model.dart';
import '../../data/models/read_history.dart';
import '../providers/history_provider.dart';
import '../providers/manga_provider.dart';
import '../widgets/cover_image.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  final MangaModel manga;
  final List<ChapterModel> chapters;
  final int initialIndex;

  const ReaderScreen({
    super.key,
    required this.manga,
    required this.chapters,
    required this.initialIndex,
  });

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  late int _currentIndex;
  late PageController _pageController;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController();
    // Modifying a provider isn't allowed during initState (it runs while
    // the widget tree is still building), so defer it to right after the
    // first frame is done.
    WidgetsBinding.instance.addPostFrameCallback((_) => _saveHistory());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _saveHistory() {
    final chapter = widget.chapters[_currentIndex];
    ref.read(historyProvider.notifier).add(
          ReadHistory(
            mangaId: widget.manga.id,
            mangaTitle: widget.manga.title,
            coverFileName: widget.manga.coverFileName,
            chapterId: chapter.id,
            chapterTitle: chapter.displayTitle,
            chapterNumber: chapter.chapter ?? '',
            readAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }

  void _goToChapter(int index) {
    if (index < 0 || index >= widget.chapters.length) return;
    setState(() {
      _currentIndex = index;
      _showControls = true;
      _pageController.dispose();
      _pageController = PageController();
    });
    _saveHistory();
  }

  @override
  Widget build(BuildContext context) {
    final chapter = widget.chapters[_currentIndex];
    final imagesAsync = ref.watch(chapterImagesProvider(chapter.id));
    final hasPrev = _currentIndex > 0;
    final hasNext = _currentIndex < widget.chapters.length - 1;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _showControls
          ? AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: Text(
                chapter.displayTitle,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.info_outline),
                  onPressed: () => _showChapterInfo(context, chapter),
                ),
              ],
            )
          : null,
      bottomNavigationBar: _showControls
          ? SafeArea(
              child: Container(
                color: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed:
                            hasPrev ? () => _goToChapter(_currentIndex - 1) : null,
                        icon: const Icon(Icons.skip_previous),
                        label: const Text('Prev'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const VerticalDivider(color: Colors.white24),
                    Expanded(
                      child: TextButton.icon(
                        onPressed:
                            hasNext ? () => _goToChapter(_currentIndex + 1) : null,
                        icon: const Icon(Icons.skip_next),
                        label: const Text('Next'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: GestureDetector(
        onTap: () => setState(() => _showControls = !_showControls),
        child: imagesAsync.when(
          data: (images) => PageView.builder(
            controller: _pageController,
            itemCount: images.length,
            itemBuilder: (context, index) => InteractiveViewer(
              maxScale: 4,
              child: CoverImage(
                imageUrl: images[index],
                fit: BoxFit.contain,
              ),
            ),
          ),
          loading: () => const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
          error: (error, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Gagal memuat gambar.',
                    style: TextStyle(color: Colors.white)),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => ref.invalidate(chapterImagesProvider(chapter.id)),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showChapterInfo(BuildContext context, ChapterModel chapter) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              chapter.displayTitle,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (chapter.publishedAt != null) ...[
              const SizedBox(height: 8),
              Text('Diterbitkan: ${chapter.publishedAt}'),
            ],
            if (chapter.pages > 0) ...[
              const SizedBox(height: 4),
              Text('Jumlah halaman: ${chapter.pages}'),
            ],
            if (chapter.groups.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Grup: ${chapter.groups.join(', ')}'),
            ],
          ],
        ),
      ),
    );
  }
}