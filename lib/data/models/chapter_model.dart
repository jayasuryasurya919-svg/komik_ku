class ChapterModel {
  final String id;
  final String? chapter;
  final String? title;
  final String? volume;
  final String? translatedLanguage;
  final DateTime? publishedAt;
  final int pages;
  final List<String> groups;
  final String? externalUrl;

  ChapterModel({
    required this.id,
    this.chapter,
    this.title,
    this.volume,
    this.translatedLanguage,
    this.publishedAt,
    this.pages = 0,
    this.groups = const [],
    this.externalUrl,
  });

  factory ChapterModel.fromJson(Map<String, dynamic> json) {
    final attributes = json['attributes'] as Map<String, dynamic>? ?? {};
    final relationships = json['relationships'] as List? ?? [];
    final groups = relationships
        .map((r) {
          final map = r as Map?;
          return map?['attributes']?['name']?.toString() ?? '';
        })
        .where((n) => n.isNotEmpty)
        .toList();

    return ChapterModel(
      id: json['id'] as String,
      chapter: attributes['chapter'] as String?,
      title: attributes['title'] as String?,
      volume: attributes['volume'] as String?,
      translatedLanguage: attributes['translatedLanguage'] as String?,
      publishedAt: DateTime.tryParse(attributes['publishedAt'] as String? ?? ''),
      pages: attributes['pages'] as int? ?? 0,
      groups: groups,
      externalUrl: attributes['externalUrl'] as String?,
    );
  }

  String get displayTitle {
    if (title != null && title!.isNotEmpty) return title!;
    return 'Chapter ${chapter ?? '?'}';
  }

  String get shortNumber {
    if (chapter == null || chapter!.isEmpty) return 'Special';
    return 'Ch. $chapter';
  }
}