import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/manga_model.dart';
import 'manga_card.dart';

class PaginatedMangaGrid extends StatefulWidget {
  final AsyncValue<List<MangaModel>> async;
  final Future<void> Function()? onRefresh;
  final Future<void> Function()? onLoadMore;
  final bool hasMore;
  final bool isLoadingMore;
  final void Function(MangaModel manga) onTap;
  final Widget? emptyHint;

  const PaginatedMangaGrid({
    super.key,
    required this.async,
    this.onRefresh,
    this.onLoadMore,
    required this.hasMore,
    required this.isLoadingMore,
    required this.onTap,
    this.emptyHint,
  });

  @override
  State<PaginatedMangaGrid> createState() => _PaginatedMangaGridState();
}

class _PaginatedMangaGridState extends State<PaginatedMangaGrid> {
  final ScrollController _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_controller.position.pixels >=
        _controller.position.maxScrollExtent - 300) {
      widget.onLoadMore?.call();
    }
  }

  Future<void> _handleRefresh() =>
      widget.onRefresh?.call() ?? Future<void>.value();

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: widget.async.when(
        data: (list) {
          if (list.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: 400,
                  child: Center(
                    child: widget.emptyHint ??
                        const Text('Tidak ada hasil.'),
                  ),
                ),
              ],
            );
          }
          final showFooter = widget.hasMore || widget.isLoadingMore;
          return GridView.builder(
            controller: _controller,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.52,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: list.length + (showFooter ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= list.length) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                );
              }
              final manga = list[index];
              return MangaCard(
                manga: manga,
                onTap: () => widget.onTap(manga),
              );
            },
          );
        },
        loading: () => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(
              height: 400,
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        ),
        error: (error, _) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 400,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Gagal memuat data.'),
                    const SizedBox(height: 4),
                    Text(
                      '$error',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _handleRefresh,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
