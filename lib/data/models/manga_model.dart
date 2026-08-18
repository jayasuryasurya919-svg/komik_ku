import '../../core/constants/api_constants.dart';

class MangaModel {
  final String id;
  final String title;
  final String? coverFileName;
  final String? description;
  final String? author;
  final String status;
  final List<String> genres;

  MangaModel({
    required this.id,
    required this.title,
    this.coverFileName,
    this.description,
    this.author,
    this.status = 'unknown',
    this.genres = const [],
  });

  factory MangaModel.fromJson(Map<String, dynamic> json) {
    final attributes = json['attributes'] as Map<String, dynamic>? ?? {};
    final titleMap = attributes['title'] as Map<String, dynamic>? ?? {};
    final title = titleMap.values.isNotEmpty
        ? titleMap.values.first.toString()
        : 'No Title';

    final descMap = attributes['description'] as Map<String, dynamic>?;
    final description = descMap != null && descMap.values.isNotEmpty
        ? descMap.values.first.toString()
        : null;

    final tagsList = attributes['tags'] as List? ?? [];
    final genres = tagsList.map((tag) {
      final map = tag as Map?;
      final nameMap = map?['attributes']?['name'] as Map<String, dynamic>?;
      return nameMap != null && nameMap.values.isNotEmpty
          ? nameMap.values.first.toString()
          : '';
    }).where((g) => g.isNotEmpty).toList();

    String? cover;
    String? author;
    final relationships = json['relationships'] as List? ?? [];
    for (final rel in relationships) {
      final map = rel as Map?;
      final type = map?['type'];
      if (type == 'cover_art') {
        cover = map?['attributes']?['fileName'] as String?;
      }
      if (type == 'author') {
        author = map?['attributes']?['name'] as String?;
      }
    }

    return MangaModel(
      id: json['id'] as String,
      title: title,
      coverFileName: cover,
      description: description,
      author: author,
      status: attributes['status'] as String? ?? 'unknown',
      genres: genres,
    );
  }

  String get coverUrl => coverFileName == null
      ? ''
      : '${ApiConstants.coverBaseUrl}/$id/$coverFileName';

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'coverFileName': coverFileName,
        'description': description,
        'author': author,
        'status': status,
        'genres': genres,
      };

  factory MangaModel.fromLocal(Map<String, dynamic> json) => MangaModel(
        id: json['id'] as String,
        title: json['title'] as String,
        coverFileName: json['coverFileName'] as String?,
        description: json['description'] as String?,
        author: json['author'] as String?,
        status: json['status'] as String? ?? 'unknown',
        genres: (json['genres'] as List? ?? [])
            .map((e) => e.toString())
            .toList(),
      );
}