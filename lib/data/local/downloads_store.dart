import 'dart:typed_data';

import 'package:hive/hive.dart';

class DownloadRecord {
  final String mangaId;
  final String mangaTitle;
  final String chapterId;
  final String chapterTitle;
  final List<Uint8List> pages;
  final int downloadedAt;

  DownloadRecord({
    required this.mangaId,
    required this.mangaTitle,
    required this.chapterId,
    required this.chapterTitle,
    required this.pages,
    required this.downloadedAt,
  });
}

/// Stores downloaded chapter pages as raw image bytes (Uint8List) so they
/// can be read without a network connection. Keyed by chapter id.
class DownloadsStore {
  static const String boxName = 'downloads_box';
  final Box<dynamic> _box;

  DownloadsStore._(this._box);

  static Future<DownloadsStore> open() async {
    final box = await Hive.openBox<dynamic>(boxName);
    return DownloadsStore._(box);
  }

  bool isDownloaded(String chapterId) => _box.containsKey(chapterId);

  DownloadRecord? _fromMap(Map<String, dynamic> map) {
    final pages = (map['pages'] as List? ?? [])
        .whereType<Uint8List>()
        .toList();
    return DownloadRecord(
      mangaId: map['mangaId'] as String,
      mangaTitle: map['mangaTitle'] as String? ?? '',
      chapterId: map['chapterId'] as String,
      chapterTitle: map['chapterTitle'] as String? ?? '',
      pages: pages,
      downloadedAt: map['downloadedAt'] as int? ?? 0,
    );
  }

  DownloadRecord? get(String chapterId) {
    final value = _box.get(chapterId);
    if (value is! Map) return null;
    return _fromMap(Map<String, dynamic>.from(value));
  }

  void save(DownloadRecord record) {
    _box.put(record.chapterId, {
      'mangaId': record.mangaId,
      'mangaTitle': record.mangaTitle,
      'chapterId': record.chapterId,
      'chapterTitle': record.chapterTitle,
      'pages': record.pages,
      'downloadedAt': record.downloadedAt,
    });
  }

  void remove(String chapterId) => _box.delete(chapterId);

  List<String> downloadedKeys() => _box.keys.cast<String>().toList();

  List<DownloadRecord> getAll() {
    final result = <DownloadRecord>[];
    for (final value in _box.values) {
      if (value is Map) {
        final record = _fromMap(Map<String, dynamic>.from(value));
        if (record != null) result.add(record);
      }
    }
    result.sort((a, b) => b.downloadedAt.compareTo(a.downloadedAt));
    return result;
  }
}
