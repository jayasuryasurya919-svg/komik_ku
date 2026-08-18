import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/chapter_model.dart';
import '../../data/models/manga_model.dart';
import '../../data/models/read_history.dart';
import '../providers/history_provider.dart';
import '../providers/manga_provider.dart';
import '../providers/reading_progress_provider.dart';
import '../providers/settings_provider.dart';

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
  late int _currentPage;
  PageController? _pageController;
  final ScrollController _webtoonController = ScrollController();
  bool _showControls = true;
  bool _webtoonRestored = false;
  bool _userScrolled = false;
  int _webtoonRetries = 0;
  List<double> _pageOffsets = [];
  Timer? _scrollDebounce;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _currentPage = _savedPageFor(_currentIndex);
    _pageController = PageController(initialPage: _currentPage);
    _webtoonController.addListener(_onWebtoonScroll);
    // Modifying a provider isn't allowed during initState (it runs while
    // the widget tree is still building), so defer it to right after the
    // first frame is done.
    WidgetsBinding.instance.addPostFrameCallback((_) => _saveHistory());
  }

  @override
  void dispose() {
    _scrollDebounce?.cancel();
    _pageController?.dispose();
    _webtoonController.dispose();
    super.dispose();
  }

  bool get _isWebtoon => ref.read(settingsProvider).readingMode == 'webtoon';

  int _savedPageFor(int chapterIndex) {
    final chapter = widget.chapters[chapterIndex];
    return ref.read(readingProgressStoreProvider).getPage(chapter.id) ?? 0;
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

  void _savePage(int page) {
    ref
        .read(readingProgressStoreProvider)
        .setPage(widget.chapters[_currentIndex].id, page);
  }

  void _goToChapter(int index) {
    if (index < 0 || index >= widget.chapters.length) return;
    final saved = _savedPageFor(index);
    setState(() {
      _currentIndex = index;
      _currentPage = saved;
      _showControls = true;
      _webtoonRestored = false;
      _userScrolled = false;
      _webtoonRetries = 0;
      _pageOffsets = [];
      _pageController?.dispose();
      _pageController = _isWebtoon ? null : PageController(initialPage: saved);
    });
    _saveHistory();
  }

  void _showChapterList(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: ListView.builder(
          itemCount: widget.chapters.length,
          itemBuilder: (context, index) {
            final chapter = widget.chapters[index];
            final isCurrent = index == _currentIndex;
            return ListTile(
              leading: Text(
                chapter.shortNumber,
                style: TextStyle(
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  color: isCurrent ? Theme.of(context).colorScheme.primary : null,
                ),
              ),
              title: Text(
                chapter.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              selected: isCurrent,
              trailing: isCurrent ? const Icon(Icons.arrow_right) : null,
              onTap: () {
                Navigator.of(sheetContext).pop();
                if (index != _currentIndex) _goToChapter(index);
              },
            );
          },
        ),
      ),
    );
  }

  void _onWebtoonScroll() {
    _scrollDebounce?.cancel();
    _scrollDebounce = Timer(const Duration(milliseconds: 200), () {
      if (!mounted || !_webtoonController.hasClients) return;
      final page = _pageAtOffset(_webtoonController.position.pixels);
      _currentPage = page;
      _savePage(page);
    });
  }

  void _computePageOffsets(ChapterPages pages) {
    if (pages.length == 0) return;
    _pageOffsets = List<double>.filled(pages.length, 0);
    double acc = 0;
    for (var i = 0; i < pages.length; i++) {
      _pageOffsets[i] = acc;
      final ctx = _pageKey(i).currentContext;
      final box = ctx?.findRenderObject() as RenderBox?;
      if (box != null) acc += box.size.height;
    }
  }

  GlobalKey _pageKey(int index) =>
      GlobalObjectKey('reader_${widget.manga.id}_page_$index');

  int _pageAtOffset(double offset) {
    int idx = 0;
    for (var i = 0; i < _pageOffsets.length; i++) {
      if (offset >= _pageOffsets[i]) idx = i;
    }
    return idx;
  }

  /// Best-effort restore for webtoon mode. Retries until page heights are
  /// measurable (images have loaded) or the user starts scrolling.
  void _restoreWebtoon(ChapterPages pages) {
    if (_webtoonRestored || _userScrolled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _userScrolled || !_webtoonController.hasClients) return;
      _computePageOffsets(pages);
      final allEmpty = _pageOffsets.every((o) => o == 0);
      if (allEmpty && _webtoonRetries < 8) {
        _webtoonRetries++;
        _restoreWebtoon(pages);
        return;
      }
      _webtoonRestored = true;
      final saved = _savedPageFor(_currentIndex).clamp(0, pages.length - 1);
      final offset = saved < _pageOffsets.length ? _pageOffsets[saved] : 0.0;
      if (_webtoonController.hasClients) _webtoonController.jumpTo(offset);
      _currentPage = saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    final chapter = widget.chapters[_currentIndex];
    final pagesAsync = ref.watch(chapterPagesProvider(chapter.id));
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
                  icon: const Icon(Icons.view_list_outlined),
                  tooltip: 'Daftar chapter',
                  onPressed: () => _showChapterList(context),
                ),
                IconButton(
                  icon: const Icon(Icons.info_outline),
                  tooltip: 'Info chapter',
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
        child: pagesAsync.when(
          data: (pages) {
            if (pages.length == 0) {
              return const Center(
                child: Text(
                  'Tidak ada halaman.',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }
            return Stack(
              children: [
                if (_isWebtoon)
                  _buildWebtoon(pages)
                else
                  _buildPaged(pages),
                if (_showControls)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 16,
                    child: Center(
                      child: _PageCounter(
                        current: _currentPage + 1,
                        total: pages.length,
                      ),
                    ),
                  ),
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
          error: (error, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Gagal memuat halaman.',
                    style: TextStyle(color: Colors.white)),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () =>
                      ref.invalidate(chapterPagesProvider(chapter.id)),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaged(ChapterPages pages) {
    final maxPage = pages.length - 1;
    // Restored progress may be stale (e.g. a chapter was re-uploaded with
    // fewer pages), so clamp to a valid range before attaching the viewer.
    if (_currentPage > maxPage) {
      _currentPage = maxPage;
      _pageController?.dispose();
      _pageController = PageController(initialPage: maxPage);
    }
    return PageView.builder(
      controller: _pageController,
      itemCount: pages.length,
      onPageChanged: (index) {
        _currentPage = index;
        _savePage(index);
      },
      itemBuilder: (context, index) => InteractiveViewer(
        maxScale: 4,
        child: _ReaderPage(pages: pages, index: index),
      ),
    );
  }

  Widget _buildWebtoon(ChapterPages pages) {
    _restoreWebtoon(pages);
    return NotificationListener<UserScrollNotification>(
      onNotification: (notification) {
        _userScrolled = true;
        return false;
      },
      child: SingleChildScrollView(
        controller: _webtoonController,
        physics: const ClampingScrollPhysics(),
        child: Column(
          children: [
            for (var i = 0; i < pages.length; i++)
              KeyedSubtree(
                key: _pageKey(i),
                child: GestureDetector(
                  onTap: () => setState(() => _showControls = !_showControls),
                  child: _ReaderPage(pages: pages, index: i),
                ),
              ),
          ],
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

class _ReaderPage extends StatelessWidget {
  final ChapterPages pages;
  final int index;

  const _ReaderPage({required this.pages, required this.index});

  @override
  Widget build(BuildContext context) {
    final bytes = pages.bytes;
    final urls = pages.urls;
    return Container(
      color: Colors.black,
      child: bytes != null
          ? Image.memory(
              bytes[index],
              fit: BoxFit.contain,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => const _ImageError(),
            )
          : _NetworkReaderPage(url: urls![index]),
    );
  }
}

/// In-memory page cache so flipping back/forward doesn't re-download images
/// while reading a session. Persists for the lifetime of the app process.
final Map<String, Uint8List> _pageByteCache = {};

/// Loads a remote page through the Dio-backed repository (which applies the
/// global DNS override + retries), then shows it via bytes. This guarantees
/// the image CDN (e.g. *.mangadex.network) resolves correctly even on
/// networks with poisoned DNS.
class _NetworkReaderPage extends ConsumerStatefulWidget {
  final String url;

  const _NetworkReaderPage({required this.url});

  @override
  ConsumerState<_NetworkReaderPage> createState() => _NetworkReaderPageState();
}

class _NetworkReaderPageState extends ConsumerState<_NetworkReaderPage> {
  Future<Uint8List>? _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Uint8List> _load() async {
    final cached = _pageByteCache[widget.url];
    if (cached != null) return cached;
    final bytes =
        await ref.read(mangaRepositoryProvider).fetchImageBytes(widget.url);
    _pageByteCache[widget.url] = bytes;
    return bytes;
  }

  void _retry() {
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            ),
          );
        }
        if (snapshot.hasError || snapshot.data == null) {
          return _ImageError(onRetry: _retry);
        }
        return Image.memory(
          snapshot.data!,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => const _ImageError(),
        );
      },
    );
  }
}

class _ImageError extends StatelessWidget {
  final VoidCallback? onRetry;

  const _ImageError({this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.broken_image_outlined, color: Colors.white38, size: 48),
          const SizedBox(height: 8),
          const Text('Gagal memuat gambar.',
              style: TextStyle(color: Colors.white54)),
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Coba lagi'),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
            ),
          ],
        ],
      ),
    );
  }
}

class _PageCounter extends StatelessWidget {
  final int current;
  final int total;

  const _PageCounter({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$current / $total',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
