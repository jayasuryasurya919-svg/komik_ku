import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          const _SectionHeader(title: 'Tampilan'),
          RadioGroup<String>(
            groupValue: settings.themeMode,
            onChanged: (v) =>
                ref.read(settingsProvider.notifier).setThemeMode(v!),
            child: Column(
              children: const [
                RadioListTile<String>(
                  title: Text('Ikuti Sistem'),
                  value: 'system',
                ),
                RadioListTile<String>(
                  title: Text('Terang'),
                  value: 'light',
                ),
                RadioListTile<String>(
                  title: Text('Gelap'),
                  value: 'dark',
                ),
              ],
            ),
          ),
          const Divider(),
          const _SectionHeader(title: 'Mode Baca'),
          RadioGroup<String>(
            groupValue: settings.readingMode,
            onChanged: (v) =>
                ref.read(settingsProvider.notifier).setReadingMode(v!),
            child: Column(
              children: const [
                RadioListTile<String>(
                  title: Text('Halaman (paged)'),
                  subtitle: Text('Geser antar halaman, satu per layar.'),
                  value: 'paged',
                ),
                RadioListTile<String>(
                  title: Text('Webtoon (scroll)'),
                  subtitle: Text('Semua halaman dalam satu guliran vertikal.'),
                  value: 'webtoon',
                ),
              ],
            ),
          ),
          const Divider(),
          const _SectionHeader(title: 'Tentang'),
          const ListTile(
            leading: Icon(Icons.auto_stories_outlined),
            title: Text('Komik Ku'),
            subtitle: Text('Versi 1.0.0'),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Sumber Data'),
            subtitle: Text(
              'Seluruh data manga berasal dari MangaDex (api.mangadex.org) '
              'dan tunduk pada ketentuan penggunaannya.',
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}