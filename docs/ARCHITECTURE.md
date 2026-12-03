# Architecture & Coding Conventions

Dokumen ini ialah sumber kebenaran untuk keputusan seni bina dan konvensyen kod. Setiap AI agent / pembangun mesti mengikutinya. Kemaskini dokumen ini apabila keputusan berubah.

## 1. Keseluruhan

- **Mobile app**: Flutter, satu codebase untuk Android & iOS.
- **Backend**: Laravel REST API, pendekatan **modular monolith** (bukan microservices).
- **Database**: PostgreSQL.
- **Auth**: Laravel Sanctum (token API untuk mobile).
- **API base path**: `/api/v1`.

## 2. Struktur backend (Laravel)

Modular monolith dengan sempadan modul jelas dalam `app/Modules`:

```
api/
├── app/
│   ├── Modules/
│   │   ├── Auth/
│   │   ├── Household/      # households, members, invitations, subscriptions
│   │   ├── Shopping/
│   │   ├── Tasks/
│   │   ├── Calendar/
│   │   ├── Expenses/
│   │   ├── Inventory/
│   │   ├── Notes/
│   │   └── Notifications/
│   └── Shared/             # response helpers, exceptions, base controller
├── routes/api.php          # semua route di bawah /api/v1
├── database/migrations/
└── tests/
```

Peraturan:
- Setiap modul punya Controller, Service, Repository/Model, Request (validation) dan Tests sendiri.
- Modul hanya berkomunikasi melalui interface/kontrak, bukan mencapai dalaman modul lain.
- Semua business rules dalam Service layer; Controller tipis.

## 3. Struktur frontend (Flutter)

Feature-first:

```
app/
├── lib/
│   ├── features/
│   │   ├── auth/
│   │   ├── household/
│   │   ├── shopping/
│   │   ├── tasks/
│   │   ├── calendar/
│   │   ├── expenses/
│   │   ├── inventory/
│   │   └── notes/
│   │       └── (setiap feature: presentation/ · application/ · domain/ · data/)
│   ├── core/               # theme, network client, widgets kongsi, utils
│   └── main.dart
└── test/
```

Peraturan:
- Asingkan presentation (UI), application (state), domain (model) dan data (API client).
- **State management**: belum dimuktamadkan — Riverpod atau Bloc. SEKALI dipilih, kekal konsisten. Jangan campur.
- Server ialah sumber data utama; cache tempatan untuk responsiveness. Online-first; offline editing kemudian.
- API base URL emulator: `http://10.0.2.2:8000/api/v1`.

## 4. Keselamatan (wajib)

- Semua trafik production HTTPS.
- Semua query household mesti melalui pemeriksaan keahlian + permission di backend. Jangan bergantung pada UI.
- Owner tidak boleh dibuang oleh Admin; pemindahan pemilikan perlu pengesahan Owner.
- Token jemputan disimpan sebagai hash, ada expiry, boleh dibatalkan. Semakan had ahli (5 untuk Free) dalam transaksi DB.
- Validation, rate limiting pada semua endpoint.
- Fail upload: semak jenis & saiz; simpan pada S3-compatible storage.
- Audit log untuk tindakan penting; backup DB berkala.
- Reka bentuk dataambil kira PDPA Malaysia.
- JANGAN commit API key, kata laluan, token. Guna `.env` (gitignored) + `.env.example`.

## 5. Database

Prinsip multi-household: setiap rekod modul mesti ada `household_id` (atau parent yang membuktikan household). Backend sahkan household sebelum baca/ubah rekod.

Jadual asas (muktamadkan semasa reka bentuk schema):
`users`, `households`, `household_members`, `household_invitations`, `subscription_plans`, `household_subscriptions`, `shopping_lists`, `shopping_items`, `tasks`, `calendar_events`, `expenses`, `budgets`, `inventory_items`, `notes`, `notifications`, `activity_logs`.

## 6. Git workflow

- Commit kecil dan kerap; commit SEBELUM perubahan besar oleh AI agent.
- Format commit: `type(scope): ringkasan` — cth. `feat(household): add member roles table`.
- Jenis: feat, fix, docs, chore, refactor, test.
- Semak diff dan uji sebelum setiap commit.
- Jangan commit `build/`, `.env`, secrets.

## 7. Workflow AI coding agent

1. Mula dengan arahan skop jelas; periksa fail berkaitan sebelum mengubah.
2. Sediakan pelan perubahan ringkas sebelum perubahan besar.
3. Pecahkan kerja kepada tugasan kecil mengikut modul & lapisan.
4. Jalankan ujian, formatter dan static analysis berkaitan.
5. Kemaskini `progress.md` selepas setiap sesi kerja.

## 8. Keputusan belum dimuktamadkan

| Keputusan | Opsi | Status |
|-----------|------|--------|
| State management | Riverpod vs Bloc | Terbuka |
| Versi Laravel/PHP | - | Terbuka (Laragon ada PHP 8.3) |
| Versi PostgreSQL | - | Terbuka |
| Ciri Premium | - | Terbuka (selain had 5 ahli) |
| Pembayaran mobile | Google Play Billing / Apple IAP | Terbuka |
| Offline mode | - | Terbuka (online-first dahulu) |
