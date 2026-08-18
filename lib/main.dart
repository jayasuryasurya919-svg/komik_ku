import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/network/ipv4_http_overrides.dart';
import 'data/local/favorites_store.dart';
import 'data/local/history_store.dart';
import 'presentation/providers/favorites_provider.dart';
import 'presentation/providers/history_provider.dart';
import 'presentation/screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = DnsOverrideHttpOverrides();
  await Hive.initFlutter();

  final favoritesStore = await FavoritesStore.open();
  final historyStore = await HistoryStore.open();

  runApp(
    ProviderScope(
      overrides: [
        favoritesStoreProvider.overrideWithValue(favoritesStore),
        historyStoreProvider.overrideWithValue(historyStore),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Komik Ku',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}