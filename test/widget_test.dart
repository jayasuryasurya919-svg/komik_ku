import 'package:flutter_test/flutter_test.dart';
import 'package:komik_ku/data/models/manga_model.dart';

void main() {
  test('MangaModel parses json and round-trips via local serialization', () {
    final json = {
      'id': 'abc-123',
      'attributes': {
        'title': {'en': 'One Piece'},
        'description': {'en': 'A pirate adventure'},
        'status': 'ongoing',
        'tags': [
          {'attributes': {'name': {'en': 'Action'}}},
          {'attributes': {'name': {'en': 'Adventure'}}},
        ],
      },
      'relationships': [
        {'type': 'cover_art', 'attributes': {'fileName': 'cover.jpg'}},
        {'type': 'author', 'attributes': {'name': 'Eiichiro Oda'}},
      ],
    };

    final manga = MangaModel.fromJson(json);
    expect(manga.id, 'abc-123');
    expect(manga.title, 'One Piece');
    expect(manga.author, 'Eiichiro Oda');
    expect(manga.coverFileName, 'cover.jpg');
    expect(manga.status, 'ongoing');
    expect(manga.genres, contains('Action'));
    expect(manga.genres, contains('Adventure'));

    final roundTrip = MangaModel.fromLocal(manga.toJson());
    expect(roundTrip.id, manga.id);
    expect(roundTrip.title, manga.title);
    expect(roundTrip.author, manga.author);
    expect(roundTrip.genres, manga.genres);
    expect(roundTrip.coverUrl, contains('abc-123/cover.jpg'));
  });

  test('MangaModel produces empty coverUrl when no cover', () {
    final manga = MangaModel(id: 'x', title: 'T');
    expect(manga.coverUrl, '');
  });
}