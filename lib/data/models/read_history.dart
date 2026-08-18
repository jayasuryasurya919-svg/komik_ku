import '../../core/constants/api_constants.dart';

class ReadHistory {
  final String mangaId;
  final String mangaTitle;
  final String? coverFileName;
  final String chapterId;
  final String chapterTitle;
  final String chapterNumber;
  final int readAt;

  ReadHistory({
    required this.mangaId,
    required this.mangaTitle,
    this.coverFileName,
    required this.chapterId,
    required this.chapterTitle,
    required this.chapterNumber,
    required this.readAt,
  });

  String get coverUrl => coverFileName == null
      ? ''
      : '${ApiConstants.coverBaseUrl}/$mangaId/$coverFileName';

  Map<String, dynamic> toJson() => {
        'mangaId': mangaId,
        'mangaTitle': mangaTitle,
        'coverFileName': coverFileName,
        'chapterId': chapterId,
        'chapterTitle': chapterTitle,
        'chapterNumber': chapterNumber,
        'readAt': readAt,
      };

  factory ReadHistory.fromJson(Map<String, dynamic> json) => ReadHistory(
        mangaId: json['mangaId'] as String,
        mangaTitle: json['mangaTitle'] as String,
        coverFileName: json['coverFileName'] as String?,
        chapterId: json['chapterId'] as String,
        chapterTitle: json['chapterTitle'] as String,
        chapterNumber: json['chapterNumber'] as String,
        readAt: json['readAt'] as int,
      );
}