import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/favorites_store.dart';
import '../../data/models/manga_model.dart';

final favoritesStoreProvider = Provider<FavoritesStore>(
  (ref) => throw UnimplementedError('FavoritesStore not overridden'),
);

final favoritesProvider = NotifierProvider<FavoritesNotifier, List<MangaModel>>(
  FavoritesNotifier.new,
);

class FavoritesNotifier extends Notifier<List<MangaModel>> {
  @override
  List<MangaModel> build() {
    return ref.watch(favoritesStoreProvider).getAll();
  }

  bool isFavorite(String id) => state.any((m) => m.id == id);

  void toggle(MangaModel manga) {
    final store = ref.read(favoritesStoreProvider);
    if (isFavorite(manga.id)) {
      store.remove(manga.id);
      state = state.where((m) => m.id != manga.id).toList();
    } else {
      store.add(manga);
      state = [manga, ...state];
    }
  }
}