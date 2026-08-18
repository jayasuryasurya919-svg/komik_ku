import 'package:hive/hive.dart';
import '../models/read_history.dart';

class HistoryStore {
  static const String boxName = 'history_box';
  final Box<dynamic> _box;

  HistoryStore._(this._box);

  static Future<HistoryStore> open() async {
    final box = await Hive.openBox<dynamic>(boxName);
    return HistoryStore._(box);
  }

  List<ReadHistory> getAll() {
    final result = <ReadHistory>[];
    for (final value in _box.values) {
      if (value is Map) {
        result.add(ReadHistory.fromJson(Map<String, dynamic>.from(value)));
      }
    }
    result.sort((a, b) => b.readAt.compareTo(a.readAt));
    return result;
  }

  void add(ReadHistory history) => _box.put(history.chapterId, history.toJson());

  void remove(String chapterId) => _box.delete(chapterId);

  void clear() => _box.clear();
}