# Sill & Sprout

**Sill & Sprout** adalah game *casual puzzle* dan *lo-fi idle plant care* berbasis **Godot Engine 4.x (GDScript)** yang memadukan mekanik *sliding block puzzle* 2048 di atas grid $5 \times 5$ (**Window 1**) dengan aktivitas menanam, merawat, dan mengoleksi tanaman di ambang jendela (**Window 2**).

---

## Daftar Isi

1. [Ringkasan Proyek (Project Overview)](#1-ringkasan-proyek-project-overview)
2. [Arsitektur & Struktur Direktori (`res://`)](#2-arsitektur--struktur-direktori-res)
3. [Data Referensi Balancing (GDD)](#3-data-referensi-balancing-gdd)
4. [Implementation Plan & Development Walkthrough](#4-implementation-plan--development-walkthrough)
   - [Fase 1 — Pondasi (Foundation)](#fase-1--pondasi-foundation)
   - [Fase 2 — Core Loop Window 1 (`Puzzle2048`)](#fase-2--core-loop-window-1-puzzle2048)
   - [Fase 3 — Core Loop Window 2 (`WindowDisplay`)](#fase-3--core-loop-window-2-windowdisplay)
   - [Fase 4 — Ekonomi, UI Popups, & Save/Load](#fase-4--ekonomi-ui-popups--saveload)
5. [Riwayat Prompt Asli Sesi Pengembangan (Session Transcript Log)](#5-riwayat-prompt-asli-sesi-pengembangan-session-transcript-log)

---

## 1. Ringkasan Proyek (Project Overview)

* **Judul Game:** Sill & Sprout
* **Genre:** Casual Puzzle / Lo-Fi Idle Simulation / Collector
* **Engine & Bahasa:** Godot 4.x (GDScript dengan *static typing* penuh)
* **Target Platform:** PC Desktop Windows (`.exe`)
* **Resolusi & Tampilan:** `1280x720` (16:9), Stretch Mode `canvas_items`, Aspect `keep`, Default Texture Filter `Linear`.
* **Kontrol Utama:**
  * **Window 1 (Papan 2048):** Tombol **`W` / `A` / `S` / `D`** untuk menggeser tile (tombol Arrow dinonaktifkan/diblokir), serta **Klik Kiri Mouse** untuk memilih Mode A/B dan menggunakan *booster* Dewdrop.
  * **Window 2 (Ambang Jendela) & UI Popups:** **Klik & Drag Mouse** untuk menaruh pot, menanam bibit, memberikan Air/Matahari, memanen Embun Pagi & Kelopak Jatuh, serta berinteraksi dengan Shop, Katalog, dan Settings.

---

## 2. Arsitektur & Struktur Direktori (`res://`)

```text
res://
├── assets/
│   ├── art/
│   │   ├── tiles/           # 16 sprite tile 2048 (Mode A & B)
│   │   ├── plants/          # 5 spesies tanaman (tahap bibit -> mekar)
│   │   ├── pots/            # 5 sprite pot
│   │   ├── environment/     # Bingkai jendela, langit pagi & malam
│   │   └── ui/              # Ikon Dewdrop, Kelopak, Shop, Katalog, Settings
│   ├── audio/
│   │   ├── bgm/             # BGM Pagi & BGM Malam (.ogg)
│   │   └── sfx/             # Geser kayu, tetes air, chime kelopak (.wav)
│   └── fonts/               # Font hand-drawn / cozy
├── autoload/                # Global Singletons (selalu aktif di background)
│   ├── GameDatabase.gd      # Data statis 5 tanaman, 5 pot, & tahapan tile 2048
│   ├── GameState.gd         # Pusat data permainan (Single Source of Truth) & timer siklus waktu
│   ├── SaveManager.gd       # Sistem Auto-Save, Load, & Reset (user://sill_and_sprout_save.json)
│   └── AudioManager.gd      # Crossfade BGM Pagi/Malam & pemutar SFX
├── scenes/
│   ├── main/
│   │   ├── Main.tscn        # Root utama pengatur Switch-Screen, TopHUD, & PopupLayer
│   │   └── Main.gd
│   ├── puzzle/              # Window 1 (2048)
│   │   ├── Puzzle2048.tscn
│   │   ├── Puzzle2048.gd
│   │   ├── Tile.tscn        # Komponen 1 kotak tile yang bisa di-tween
│   │   └── Tile.gd
│   ├── window_display/      # Window 2 (Ambang Jendela)
│   │   ├── WindowDisplay.tscn
│   │   ├── WindowDisplay.gd
│   │   ├── PotSlot.tscn     # 1 slot pot (target Drag-and-Drop)
│   │   ├── PotSlot.gd
│   │   ├── Dewdrop.tscn     # Objek embun pagi yang bisa diklik
│   │   ├── Dewdrop.gd
│   │   ├── FallingPetal.tscn# Objek kelopak jatuh yang bisa diklik
│   │   └── FallingPetal.gd
│   └── ui/                  # Popup modular
│       ├── ShopPopup.tscn & ShopPopup.gd
│       ├── CatalogPopup.tscn & CatalogPopup.gd
│       ├── SettingsPopup.tscn & SettingsPopup.gd
│       └── MilestonePopup.tscn & MilestonePopup.gd
└── scripts/
    └── DragItemToken.gd     # Komponen kartu item Drag-and-Drop di baki bawah Window 2
```

---

## 3. Data Referensi Balancing (GDD)

### A. 5 Spesies Tanaman

| ID | Nama Spesies | Kebutuhan Air (Awan Hujan) | Kebutuhan Cahaya (Matahari Penuh) | Karakteristik |
| :--- | :--- | :---: | :---: | :--- |
| `cactus` | Kaktus | 1 | 3 | Hemat air, butuh banyak cahaya |
| `orchid` | Anggrek Bulan Mini | 3 | 1 | Suka lembap, cahaya teduh |
| `lavender` | Lavender | 2 | 2 | Seimbang |
| `jasmine` | Melati | 2 | 3 | Butuh ekstra cahaya untuk mekar |
| `violet` | African Violet | 3 | 2 | Butuh ekstra kelembapan |

### B. 5 Jenis Pot (Pot Shop)

| ID | Nama Pot | Harga (Kelopak) | Keterangan |
| :--- | :--- | :---: | :--- |
| `terracotta` | Pot Terakota Klasik | 0 | Gratis 5 buah di awal permainan |
| `ceramic_white` | Pot Keramik Putih Minimalis | 10 | Tier 2 |
| `vintage_teacup` | Pot Cangkir Teh Vintage | 25 | Tier 3 |
| `rattan_knit` | Pot Anyaman Rotan / Rajut | 40 | Tier 4 |
| `pastel_cat` | Pot Kucing Lukis Pastel | 60 | Tier 5 |

---

## 4. Implementation Plan & Development Walkthrough

### Fase 1 — Pondasi (Foundation)
* **Konfigurasi `project.godot`:**
  * Resolusi viewport `1280x720`, stretch mode `canvas_items`, aspect `keep`, default canvas texture filter `Linear`.
  * Input map `move_up` (`W`), `move_down` (`S`), `move_left` (`A`), dan `move_right` (`D`).
  * Pendaftaran 4 Global Autoloads secara berurutan: `GameDatabase`, `GameState`, `SaveManager`, `AudioManager`.
* **Implementasi 4 Autoloads:**
  * `GameDatabase.gd`: Menyimpan konstanta spesifikasi 5 tanaman, 5 pot, serta tahapan tile Mode A (`2`–`64`) dan Mode B (`2`–`32`).
  * `GameState.gd`: Menyimpan seluruh progres permainan (*Single Source of Truth*), state kedua papan 2048 (`nursery_grid` dan `weather_grid`), state 5 slot ambang jendela (`window_slots`), daftar item katalog yang terbuka (`unlocked_plants`, `unlocked_pots`), dan timer siklus waktu global `240.0` detik (`0.0–120.0` = Pagi, `120.0–240.0` = Malam).
  * `SaveManager.gd`: Mengelola serialisasi JSON otomatis ke `user://sill_and_sprout_save.json` beserta fitur `reset_all_progress()`.
  * `AudioManager.gd`: Mengelola 2 `AudioStreamPlayer` BGM Pagi/Malam dengan *crossfade* `create_tween()`, pemutar SFX, serta kontrol volume & mute.
* **Scene Utama (`Main.tscn` & `Main.gd`):**
  * Mengatur perpindahan layar (`SwitchScreenButton`) antara `Puzzle2048` (Window 1) dan `WindowDisplay` (Window 2), indikator progress siklus Pagi/Malam (`CycleIndicator`), serta `PopupLayer`.

### Fase 2 — Core Loop Window 1 (`Puzzle2048`)
* **Mekanik Grid $5 \times 5$ & Animasi Tween (`Puzzle2048.gd` & `Tile.gd`):**
  * Kalkulasi matriks $5 \times 5$ dipisahkan dari animasi visual `Tile.tscn` (`play_spawn_anim`, `play_merge_pulse`, `play_harvest_and_free`, `play_clear_and_free`).
  * **Mode A — Meja Pembibitan (`nursery_grid`):** Menggabungkan Benih (`2`) $\rightarrow$ Kecambah (`4`) $\rightarrow$ Tunas Kecil (`8`) $\rightarrow$ Batang Berdaun (`16`) $\rightarrow$ Kuncup Mekar (`32`) $\rightarrow$ **Tanaman Siap Pindah (`64`)**. Saat mencapai level `64`, tile langsung **Auto-Harvest** dan menambah `GameState.seedlings_ready += 1`.
  * **Mode B — Siklus Cuaca (`weather_grid`):** Memiliki 2 jalur terpisah (**Jalur Air** dan **Jalur Matahari**) yang hanya bisa bergabung dengan sesama jalurnya pada level yang sama (`2` hingga `32`). Saat mencapai level `32`, tile langsung **Auto-Harvest** menjadi `GameState.rain_clouds += 1` (Awan Hujan) atau `GameState.full_suns += 1` (Matahari Penuh).
* **Booster Dewdrop & Deteksi Stuck:**
  * Tombol **Gunakan Dewdrop** mengurangi `GameState.dewdrops -= 1` dan menyapu bersih area $3 \times 3$ di tengah papan.
  * Apabila 25 petak penuh, tidak ada pasangan bersebelahan yang bisa digabung, dan `dewdrops == 0`, papan menampilkan overlay lembut: *"Papan penuh — tunggu Embun Pagi di jendela"*.
* **Penyesuaian Input Keyboard & Mouse:**
  * Pergerakan tile di Window 1 eksklusif menggunakan tombol **`W` / `A` / `S` / `D`**.
  * Tombol **Arrow Keys** diblokir penuh sehingga tidak menimbulkan efek navigasi/fokus UI apa pun pada Window 1.
  * Pemilihan Mode A/B dan penggunaan Dewdrop dilakukan murni menggunakan **klik kiri mouse** (`focus_mode = FOCUS_NONE`).

### Fase 3 — Core Loop Window 2 (`WindowDisplay`)
* **5 Slot Pot & Drag-and-Drop (`PotSlot.gd` & `DragItemToken.gd`):**
  * Menggunakan sistem *Drag-and-Drop* bawaan Godot (`_get_drag_data`, `_can_drop_data`, `_drop_data`).
  * Pemain men-drag **Pot** dari baki bawah ke slot kosong.
  * Pemain men-drag **Tanaman Siap Pindah** ke pot kosong untuk menanam spesies secara acak (**RNG** dari 5 spesies).
  * Pemain men-drag **Awan Hujan** (`+1 Air`) dan **Matahari Penuh** (`+1 Surya`) ke tanaman hingga memenuhi kebutuhan spesifik spesiesnya (tahap visual: **Bibit** $\rightarrow$ **Tumbuh / Remaja** $\rightarrow$ **Mekar Penuh**).
* **Embun Pagi (`Dewdrop.tscn`) & Aturan Hangus:**
  * Setiap pergantian siklus menuju Pagi (`time_phase_changed(true)`), **1 Embun Pagi** wajib muncul di titik khusus kaca jendela (**Anti Soft-Lock** meskipun 5 slot pot kosong).
  * Untuk setiap tanaman sehat yang sudah tertanam, terdapat peluang acak **`50%`** (`PLANT_DEWDROP_SPAWN_CHANCE = 0.50`) untuk memunculkan Embun Pagi di atas daunnya saat siklus Pagi dimulai. Tanaman yang baru ditanam pada pagi hari tidak langsung memunculkan embun.
  * **Aturan Hangus:** Ketika progress bar Pagi mencapai setengah (**`50%`**), seluruh `Dewdrop` yang belum diambil akan otomatis hangus dan menghilang (`expire_dewdrop()`).
* **Kelopak Jatuh (`FallingPetal.tscn`):**
  * Gugur secara berkala dari tanaman yang sudah **Mekar Penuh** dengan interval acak **`15–55 detik`** (`PETAL_CHECK_INTERVAL_MIN = 15.0`, `PETAL_CHECK_INTERVAL_MAX = 55.0`). Diklik untuk menambah `GameState.petals += 1`.

### Fase 4 — Ekonomi, UI Popups, & Save/Load
* **`ShopPopup.tscn` & `ShopPopup.gd`:**
  * Toko pembelian 5 variasi pot menggunakan mata uang `GameState.petals` (`0`, `10`, `25`, `40`, `60` Kelopak). Otomatis membuka pot di katalog dan menyimpan permainan.
* **`CatalogPopup.tscn` & `CatalogPopup.gd`:**
  * Menampilkan koleksi 5 spesies tanaman dan 5 jenis pot. Item yang belum dikoleksi tampil sebagai **siluet gelap** (`???`), sedangkan item yang sudah terbuka tampil berwarna lengkap dengan detail kebutuhan Air & Matahari.
* **`SettingsPopup.tscn` & `SettingsPopup.gd`:**
  * Slider volume (`0%–100%`) dan tombol `Mute` untuk BGM & SFX yang tersimpan otomatis ke file JSON.
  * Tombol **Reset Keseluruhan Progres** yang dilengkapi dialog konfirmasi (`ConfirmOverlay`) untuk memanggil `SaveManager.reset_all_progress()`.
* **`MilestonePopup.tscn` & `MilestonePopup.gd`:**
  * Muncul satu kali saat pemain berhasil mengoleksi seluruh 5 spesies tanaman (mekar penuh) dan 5 jenis pot (*"Window Garden Complete!"*), lalu permainan tetap berlanjut (*endless*).

---

## 5. Riwayat Prompt Asli Sesi Pengembangan (Session Transcript Log)

Berikut adalah seluruh riwayat prompt asli pengguna dari awal sesi yang diambil langsung dari log transkrip sesi (`.gemini/antigravity-cli/brain/e0cb4bee-b184-46be-aa95-164bdbaf3c45/.system_generated/logs/transcript_full.jsonl`), ditampilkan **apa adanya tanpa diubah atau diringkas**:

### Prompt 1 (Step 0 — `2026-11-23T23:17:35+07:00`)
```text
baca panduan arsitekturnya di "D:\Kuliah\Semester 5\Generative AI\Sill & Sprout\panduan_konteks_project_sill_sprout.md"
```

### Prompt 2 (Step 4 — `2026-11-23T23:20:50+07:00`)
```text
kerjakan fase 1 sesuai dengan instruksi yang ada
```

### Prompt 3 (Step 31 — `2026-11-23T23:52:23+07:00`)
```text
lanjutkan pengerjaan ke fase 2 sesuai dengan instruksi yang sudah ada
```

### Prompt 4 (Step 39 — `2026-11-24T00:08:03+07:00`)
```text
perbaikan pada input keyboard. w/a/s/d untuk menggerakkan tile saja dan input arrow tidak memiliki efek apapun pada window satu. pemilihan mode dan penggunaan dewdrops menggukan mouse klik
```

### Prompt 5 (Step 51 — `2026-11-24T00:13:33+07:00`)
```text
lanjutkan ke fase 3 mengikuti intruksi yang sudah ada dan penyesuaian pada perubahan input keyboard yang sudah berjalan
```

### Prompt 6 (Step 66 — `2026-11-24T00:26:02+07:00`)
```text
perbaikan kemunculan kelopak jatuh, buat intensitas munculnya kelopak jatuh menjadi lebih jarang
```

### Prompt 7 (Step 73 — `2026-11-24T00:40:29+07:00`)
```text
untuk embun pagi buat kemunculannya acak dari tanaman yang ada. Tanaman yang tertanam pada pagi hari tidak akan selalu muncul embun pagi
```

### Prompt 8 (Step 80 — `2026-11-24T00:49:44+07:00`)
```text
perbaikan dewdrop: buat chance spawn nya menjadi 50% untuk setiap tanaman yang ada. ketika bar pagi sudah mencapai setengah dan dewdrop tidak diambil akan hangus.
perbaikan fallingpetal: intervalnya menjadi 15-55 second
```

### Prompt 9 (Step 91 — `2026-11-24T00:56:45+07:00`)
```text
lanjutkan ke fase 4 sesuai dengan instruksi yang ada dan penyesuaian dengan beberapa perbaikan yang sudah dilakukan
```

### Prompt 10 (Step 118 — `2026-11-24T01:21:48+07:00`)
```text
buatkan file README.md di root folder proyek ini dengan menggabungkan isi artifact (walkthrough.md / implementation_plan.md) dan seluruh riwayat prompt asli yang saya berikan dari awal sesi ini (ambil dari log transkrip sesi di folder .gemini/antigravity-cli/brain/). Susun dengan format Markdown yang rapi dan mudah dibaca di GitHub, tapi biarkan teks prompt asli saya tertulis apa adanya tanpa diubah atau diringkas.
```
