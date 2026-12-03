# RumahKita

Aplikasi pengurusan rumah dan keluarga untuk pengguna di Malaysia. Menyatukan urusan harian rumah dalam satu aplikasi: senarai barangan, tugasan rumah, kalendar keluarga, bil dan perbelanjaan, inventori serta nota bersama.

Lihat `docs/blueprint.md` untuk pelan produk penuh, dan `progress.md` untuk log perkembangan.

## Struktur repo

```
rumahkita/
├── app/    # Flutter mobile app (Android & iOS, satu codebase)
├── api/    # Laravel REST API (modular monolith, /api/v1)
└── docs/   # Dokumentasi produk, architecture dan coding conventions
```

## Teknologi

- **Mobile**: Flutter
- **Backend**: Laravel + Sanctum (token auth)
- **Database**: PostgreSQL
- **Push notification**: Firebase Cloud Messaging + APNs
- **API docs**: OpenAPI/Swagger

## Persekitaran pembangunan (Windows)

- Development di PC Windows melalui Laragon (`D:\laragon`).
- Android Emulator akses Laravel host melalui `http://10.0.2.2:8000/api/v1` (bukan localhost).
- iOS build/signing memerlukan macOS (fasa kemudian).

## Peranan ahli household

Owner · Admin · Adult Member · Member · Viewer — semua permission diperiksa di backend.

## Pelan fasa

| Fasa | Skop |
|------|------|
| 0 | Setup persekitaran (Flutter, Laravel, PostgreSQL, Git, emulator) |
| 1 | Auth, household, keahlian, jemputan, role, had Free (5 ahli) |
| 2 | Shopping List, Home Tasks, Family Calendar, notifikasi |
| 3 | Bills & Expenses, Inventory, Family Notes |
| 4 | Monetization (langganan Premium household) |
| 5 | AI Assistant |
| 6 | Release readiness (Android, kemudian iOS) |

## Keputusan belum dimuktamadkan

- State management Flutter: Riverpod vs Bloc
- Versi Laravel/PHP/PostgreSQL yang dipin
- Identiti visual muktamad (cadangan: warm minimalist, krim + hijau sage)
- Ciri Premium selain had 5 ahli; kaedah pembayaran; offline mode

## Rujukan

- [Flutter (Windows)](https://docs.flutter.dev/get-started/install/windows/mobile)
- [Android Studio](https://developer.android.com/studio)
- [Laravel](https://laravel.com/)
- [PostgreSQL](https://www.postgresql.org/)
- [Firebase Cloud Messaging](https://firebase.google.com/docs/cloud-messaging)
