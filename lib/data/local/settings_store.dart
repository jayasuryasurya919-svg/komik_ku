import 'package:hive/hive.dart';

class AppSettings {
  final String themeMode;
  final String readingMode;

  const AppSettings({
    this.themeMode = 'system',
    this.readingMode = 'paged',
  });

  AppSettings copyWith({String? themeMode, String? readingMode}) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      readingMode: readingMode ?? this.readingMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode,
        'readingMode': readingMode,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        themeMode: json['themeMode'] as String? ?? 'system',
        readingMode: json['readingMode'] as String? ?? 'paged',
      );
}

class SettingsStore {
  static const String boxName = 'settings_box';
  static const String _key = 'settings';
  final Box<dynamic> _box;

  SettingsStore._(this._box);

  static Future<SettingsStore> open() async {
    final box = await Hive.openBox<dynamic>(boxName);
    return SettingsStore._(box);
  }

  AppSettings read() {
    final value = _box.get(_key);
    if (value is Map) {
      return AppSettings.fromJson(Map<String, dynamic>.from(value));
    }
    return const AppSettings();
  }

  void write(AppSettings settings) => _box.put(_key, settings.toJson());
}
