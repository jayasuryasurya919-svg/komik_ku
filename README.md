# Komik Ku

Aplikasi Flutter untuk membaca manga dari **MangaDex** (API v5), dengan fokus pada jaringan yang memblokir MangaDex (workaround DNS via DNS-over-HTTPS).

## Fitur

- **Beranda** - Daftar manga Populer & Terbaru (infinite scroll + pull-to-refresh), serta bar "Lanjutkan Baca".
- **Cari** - Pencarian judul (debounce 500ms), filter genre & status.
- **Detail** - Sinopsis, genre, status, daftar chapter, tombol favorit & unduh chapter.
- **Pembaca** - Mode halaman (paged) & webtoon (scroll vertikal), penghitung halaman, restore posisi baca per chapter, lompat chapter, zoom (max 4x).
- **Koleksi** - Tab Favorit, Riwayat (bisa dihapus/hapus semua), dan Unduhan (chapter yang disimpan untuk baca offline).
- **Pengaturan** - Mode tema (sistem/terang/gelap), pilihan mode baca, halaman tentang.

## Arsitektur

```
lib/
├── core/            # Konstanta API & lapisan jaringan (Dio, DNS override)
├── data/
│   ├── local/       # Hive store: favorit, riwayat, progres baca, unduhan, pengaturan
│   ├── models/      # MangaModel, ChapterModel, ReadHistory, dll.
│   └── repositories/# MangaRepository (semua panggilan API MangaDex)
├── domain/          # (reserved)
└── presentation/
    ├── providers/   # Riverpod providers
    ├── screens/     # Home, Detail, Reader, Search, Favorites, Settings
    └── widgets/     # MangaCard, CoverImage, dll.
```

## Catatan Jaringan (DNS Override)

Beberapa ISP mem-bypass DNS sehingga `api.mangadex.org` tidak dapat diakses.
`lib/core/network/ipv4_http_overrides.dart` memuat `HttpOverrides` yang
meresolusi `*.mangadex.org` via DNS-over-HTTPS Cloudflare (1.1.1.1) dan
terhubung langsung ke IP asli (tetap memakai SNI/verifikasi sertifikat).
Fungsi `installDnsOverride()` dipanggil dari `main.dart` dan menjadi no-op
di platform web (browser menangani DNS sendiri).

## Menjalankan

```sh
flutter pub get
flutter run          # jalankan di perangkat/emulator
flutter run -d chrome # web
flutter analyze      # lint
flutter test         # unit test
```

## Lisensi API

Semua data berasal dari [MangaDex](https://mangadex.org) dan tunduk pada
ketentuan penggunaannya.
