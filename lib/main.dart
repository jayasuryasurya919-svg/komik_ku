import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app.dart';
import 'core/network/dns_override.dart' as dns;
import 'data/local/downloads_store.dart';
import 'data/local/favorites_store.dart';
import 'data/local/history_store.dart';
import 'data/local/reading_progress_store.dart';
import 'data/local/settings_store.dart';
import 'presentation/providers/downloads_provider.dart';
import 'presentation/providers/favorites_provider.dart';
import 'presentation/providers/history_provider.dart';
import 'presentation/providers/reading_progress_provider.dart';
import 'presentation/providers/settings_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  dns.installDnsOverride();
  await Hive.initFlutter();

  final favoritesStore = await FavoritesStore.open();
  final historyStore = await HistoryStore.open();
  final settingsStore = await SettingsStore.open();
  final downloadsStore = await DownloadsStore.open();
  final readingProgressStore = await ReadingProgressStore.open();

  runApp(
    ProviderScope(
      overrides: [
        favoritesStoreProvider.overrideWithValue(favoritesStore),
        historyStoreProvider.overrideWithValue(historyStore),
        settingsStoreProvider.overrideWithValue(settingsStore),
        downloadsStoreProvider.overrideWithValue(downloadsStore),
        readingProgressStoreProvider.overrideWithValue(readingProgressStore),
      ],
      child: const MyApp(),
    ),
  );
}
