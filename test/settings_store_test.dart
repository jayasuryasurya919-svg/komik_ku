import 'package:flutter_test/flutter_test.dart';
import 'package:komik_ku/data/local/settings_store.dart';

void main() {
  group('AppSettings', () {
    test('defaults to system theme and paged reading mode', () {
      const settings = AppSettings();
      expect(settings.themeMode, 'system');
      expect(settings.readingMode, 'paged');
    });

    test('round-trips through json', () {
      const settings = AppSettings(themeMode: 'dark', readingMode: 'webtoon');
      final json = settings.toJson();
      final restored = AppSettings.fromJson(json);
      expect(restored.themeMode, 'dark');
      expect(restored.readingMode, 'webtoon');
    });

    test('copyWith only changes the provided fields', () {
      const settings = AppSettings(themeMode: 'light', readingMode: 'paged');
      final updated = settings.copyWith(readingMode: 'webtoon');
      expect(updated.themeMode, 'light');
      expect(updated.readingMode, 'webtoon');
    });

    test('fromJson falls back to defaults for missing keys', () {
      final restored = AppSettings.fromJson(const {});
      expect(restored.themeMode, 'system');
      expect(restored.readingMode, 'paged');
    });
  });
}