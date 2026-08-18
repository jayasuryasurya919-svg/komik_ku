import 'package:hive/hive.dart';

/// Persists the last read page per chapter so the reader can resume where
/// the user left off. Keyed by chapter id, value is the page index.
class ReadingProgressStore {
  static const String boxName = 'reading_progress_box';
  final Box<dynamic> _box;

  ReadingProgressStore._(this._box);

  static Future<ReadingProgressStore> open() async {
    final box = await Hive.openBox<dynamic>(boxName);
    return ReadingProgressStore._(box);
  }

  int? getPage(String chapterId) {
    final value = _box.get(chapterId);
    return value is int ? value : null;
  }

  void setPage(String chapterId, int page) => _box.put(chapterId, page);

  void remove(String chapterId) => _box.delete(chapterId);
}
