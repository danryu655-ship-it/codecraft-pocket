# CodeCraft Pocket

<img src="assets/icon.png" alt="Logo CodeCraft Pocket" width="96">

Aplikasi Android belajar pemrograman: **Belajar Dimanapun** — belajar di HP, praktik di laptop.

![Konsep UI CodeCraft Pocket](docs/concept.webp)

*Konsep UI acuan CodeCraft Pocket — Track Picker, Lesson Screen, dan Bug Lab. Tampilan aplikasi v0.4.0 dibuat mengikuti konsep ini.*

Pilih satu bahasa — di dalam track, semua tab (Belajar, Ujian, Bug Lab, Hafalan, Praktik) hanya berisi bahasa itu, tidak tercampur.

Track v0.4.0: Python, Dart & Flutter, Java, JavaScript, Rust, dan **Blood** (bahasa baru untuk AI agent, masih **early pre-alpha** — sintaks bisa berubah, jangan untuk produksi; materi berdasarkan dokumentasi resmi per 2 Jan 2027).
Tiap track dibuka tangga contoh coding bertahap makin rumit, **tangga 1–6 lengkap** (6 contoh per bahasa, 36 total):
**Tangga 1 Hello World** (Pemula) · **Tangga 2** (Pemula+) Struk Belanja (Python), Kartu Profil (Flutter), Kalkulator Nilai (Java), Struk Belanja Web (JavaScript), Konverter Suhu (Rust) · **Tangga 3** (Menengah) Tebak Angka (Python), Penghitung Tap (Flutter), Kasir Sederhana (Java), Tombol Penghitung (JavaScript), Tebak Angka (Rust) · **Tangga 4** (Menengah+) Daftar Belanja (Python), Daftar Menu (Flutter), Daftar Nama (Java), Daftar Tugas (JavaScript), Daftar Belanja (Rust) · **Tangga 5** (Lanjutan) Kasir Warung (Python), Form Sederhana (Flutter), Rekening Bank (Java), Data dari JSON (JavaScript), Struct Produk (Rust) · **Tangga 6 Proyek Mini** Pengelola Nilai Kelas (Python), Aplikasi Catatan (Flutter), Perpustakaan Mini (Java), Pencari Cuaca Tiruan (JavaScript), Pengelola Inventaris (Rust), Pengelola Tugas (Blood) — tiap contoh berisi kode, penjelasan baris demi baris, langkah menjalankannya di laptop, hasil yang diharapkan, dan tantangan kecil. Lalu 10 micro-lesson per bahasa (60 total; tutorial konsep + contoh kode dijelaskan + kuis trace + praktik laptop per pelajaran), 6 kasus Bug Detective per bahasa (36 total), 12 flashcard sintaks per bahasa (72 total), dan tutorial persiapan laptop.

Offline-first, tanpa login, progres + streak + review queue tersimpan lokal per bahasa. Profil bisa diedit (nama, status, warna avatar) dengan UID lokal `CCP-XXXXXX` yang dibuat sekali di perangkat ini. Splash screen logo 10 detik dengan efek loading (ketuk untuk lewati).

Package: `com.danryu.codecraftpocket` · Flutter · Bahasa Indonesia.
