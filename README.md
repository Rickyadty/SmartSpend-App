# SmartSpend Mobile (Flutter & Dart)

Versi mobile Flutter & Dart dari [SmartSpend](https://github.com/Rickyadty/SmartSpend) — aplikasi perencanaan anggaran dan asisten AI keuangan pribadi untuk mahasiswa di Indonesia.

## Fitur Utama

- **Neumorphic Soft UI**: Palet warna identik dengan versi web (`#E4E6EF` surface, `#0A1F4D` deep navy, tipografi bundel `Plus Jakarta Sans` tanpa fetch HTTP saat runtime).
- **Navigasi Adaptif**: Floating pill bottom navigation pada layar mobile (`<= 720dp`) dan sidebar Neumorphic pada tablet/web (`> 720dp`).
- **Dual Backend**:
  - **Mode Lokal / Demo (default)**: Langsung berjalan offline menggunakan `SharedPreferences` dengan 11 kategori default mahasiswa dan contoh data demo (*Budi Santoso*, mencakup status budget `Aman`, `Hampir habis`, dan `Terlewat`).
  - **Supabase Cloud**: Terhubung langsung ke skema SQL dan RPC `supabase/migrations/20261224000001_initial_schema.sql` (`approve_and_apply_budget_action`, `seed_default_categories_for_user`).
- **Perhitungan Deterministik (Integer Sen)**: Ringkasan transaksi, pemakaian budget, distribusi pengeluaran, dan kapasitas tabungan (aturan aman 70/30) dihitung dengan integer sen untuk mencegah selisih floating-point.
- **SmartSpend AI & Persetujuan Manual (Human-in-the-Loop)**:
  - Allowlist 6 tool (`get_transactions`, `get_budget_summary`, `analyze_expenses`, `calculate_savings_capacity`, `propose_budget`, serta pemblokiran keras `apply_budget`).
  - Mode **Gemini AI** (via `--dart-define=GEMINI_API_KEY=...` atau konfigurasi di Pengaturan) dengan fallback model otomatis ke `gemini-3.5-flash-lite`.
  - Mode **Analisis Lokal** deterministik saat kunci Gemini API belum diisi.
  - State machine persetujuan eksplisit + pengecekan proposal usang (> 7 hari, kategori hilang, atau batas budget sudah berubah).

## Menjalankan Aplikasi

### 1. Mode Demo / Offline (Tanpa Konfigurasi Tambahan)

```bash
cd smartspend_mobile
flutter pub get
flutter run
```

Pilih **Coba Mode Demo** pada halaman awal untuk langsung menjelajahi seluruh fitur.

### 2. Mode Cloud (Supabase + Gemini AI)

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY \
  --dart-define=GEMINI_API_KEY=YOUR_GEMINI_API_KEY \
  --dart-define=GEMINI_MODEL=gemini-3.5-flash-lite
```

> Jangan pernah mengunggah API key asli ke repositori.

## Struktur Proyek

```text
lib/
├── core/config/            # AppConfig (--dart-define)
├── domain/
│   ├── agent/              # State machine & pengecekan proposal usang
│   ├── finance/            # Kalkulasi budget, tabungan 70/30, ringkasan transaksi
│   ├── models/             # Model domain immutable & JSON serialization
│   ├── utils/              # Format Rupiah integer-sen & tanggal Indonesia
│   └── validations/        # Validator input berbahasa Indonesia
├── data/
│   ├── repositories/       # SmartSpendRepository (Local & Supabase)
│   └── services/           # SettingsStorage & AI Agent (Gemini + Lokal)
└── ui/
    ├── core/               # Theme, widget Neumorphic, AppShell, GoRouter, AppScope
    └── features/           # Welcome, Auth, Onboarding, Dashboard, Transaksi, Budget, AI, Persetujuan, Pengaturan
```

## Pengujian & Analisis Statis

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

---

SmartSpend adalah alat bantu perencanaan anggaran dan edukasi keuangan, bukan bank, layanan pembayaran, atau penasihat keuangan berlisensi.
