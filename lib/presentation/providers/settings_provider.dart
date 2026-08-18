import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/settings_store.dart';

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => throw UnimplementedError('SettingsStore not overridden'),
);

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    return ref.watch(settingsStoreProvider).read();
  }

  void setThemeMode(String mode) {
    final next = state.copyWith(themeMode: mode);
    ref.read(settingsStoreProvider).write(next);
    state = next;
  }

  void setReadingMode(String mode) {
    final next = state.copyWith(readingMode: mode);
    ref.read(settingsStoreProvider).write(next);
    state = next;
  }
}
