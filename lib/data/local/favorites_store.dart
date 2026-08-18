import 'package:hive/hive.dart';
import '../models/manga_model.dart';

class FavoritesStore {
  static const String boxName = 'favorites_box';
  final Box<dynamic> _box;

  FavoritesStore._(this._box);

  static Future<FavoritesStore> open() async {
    final box = await Hive.openBox<dynamic>(boxName);
    return FavoritesStore._(box);
  }

  List<MangaModel> getAll() {
    final result = <MangaModel>[];
    for (final value in _box.values) {
      if (value is Map) {
        result.add(MangaModel.fromLocal(Map<String, dynamic>.from(value)));
      }
    }
    return result;
  }

  bool isFavorite(String id) => _box.containsKey(id);

  void add(MangaModel manga) => _box.put(manga.id, manga.toJson());

  void remove(String id) => _box.delete(id);
}