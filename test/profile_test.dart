import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:codecraft_pocket/data.dart';
import 'package:codecraft_pocket/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Font asli agar lebar teks seperti di HP (bukan font uji Ahem).
    final home = Platform.environment['HOME']!;
    final dir = '$home/flutter/bin/cache/artifacts/material_fonts';
    Future<void> load(String family, List<String> files) async {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(
          File('$dir/$f').readAsBytes().then((b) => ByteData.view(b.buffer)),
        );
      }
      await loader.load();
    }

    await load('Roboto', [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
      'Roboto-Black.ttf',
    ]);
    await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
    SharedPreferences.setMockInitialValues({
      'streak': 3,
      'profile_name': 'Sinta',
      'profile_title': 'Calon Developer',
    });
    await Progress.init();
  });

  test('UID format CCP-XXXXXX tanpa karakter ambigu dan stabil', () async {
    final uid = await Profile.ensureUid();
    expect(uid, matches(RegExp(r'^CCP-[A-HJ-NP-Z2-9]{6}$')));
    expect(Profile.isValidUid(uid), isTrue);
    expect(Profile.isValidUid('CCP-0O1I23'), isFalse);
    // Ganti nama/status/warna tidak mengubah UID.
    await Profile.save(name: 'Sinta Baru', title: 'Flutter Dev', colorIndex: 4);
    expect(await Profile.ensureUid(), uid);
    expect(Profile.uid, uid);
    expect(Profile.name, 'Sinta Baru');
    expect(Profile.title, 'Flutter Dev');
    expect(Profile.colorIndex, 4);
    expect(Profile.initial, 'S');
    // Kembalikan untuk test widget di bawah.
    await Profile.save(name: 'Sinta', title: 'Calon Developer', colorIndex: 0);
  });

  testWidgets('sapaan Beranda memakai nama, edit profil + salin UID', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
        home: const HomeShell(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Halo, Sinta!'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('UID ${Profile.uid}'), findsOneWidget);
    expect(find.text('Edit Profil'), findsOneWidget);

    // Ketuk baris UID -> tersalin + snackbar.
    await tester.tap(find.text('UID ${Profile.uid}'));
    await tester.pumpAndSettle();
    expect(copied, Profile.uid);
    expect(find.text('UID disalin'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Edit nama -> simpan -> kartu profil berubah, UID tetap.
    final uidBefore = Profile.uid;
    await tester.tap(find.text('Edit Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Simpan Profil'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Raka');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Profil'));
    await tester.pumpAndSettle();
    expect(Profile.name, 'Raka');
    expect(Profile.uid, uidBefore);
    expect(find.text('Raka'), findsOneWidget);
    expect(find.text('UID $uidBefore'), findsOneWidget);

    // Nama kosong ditolak.
    await tester.tap(find.text('Edit Profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '   ');
    await tester.tap(find.text('Simpan Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Nama tidak boleh kosong'), findsOneWidget);
    expect(Profile.name, 'Raka');
  });

  testWidgets('splash 10 detik lalu ke Beranda', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
        home: const BootPage(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Belajar Dimanapun'), findsOneWidget);
    expect(find.text('Ketuk untuk lewati'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.textContaining('Halo,'), findsOneWidget);
  });

  testWidgets('ketuk splash melewati setelah init', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
        home: const BootPage(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SplashScreen), findsOneWidget);
    // Beri waktu init asli (SharedPreferences) selesai.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byType(SplashScreen));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.textContaining('Halo,'), findsOneWidget);
  });

  test(
    'Hello World ada di semua track, kode + run benar, selesai persisten',
    () async {
      const expectedRun = {
        'python': 'python hello.py',
        'flutter': 'flutter run',
        'java': 'javac HelloWorld.java && java HelloWorld',
        'javascript': 'node hello.js',
        'rust': 'cargo run',
        'blood': 'blood check && blood test && blood run',
      };
      expect(tracks.length, 6);
      for (final t in tracks) {
        final ex = helloExample(t);
        expect(ex, isNotNull, reason: t.id);
        expect(ex!.title, contains('Hello World'), reason: t.id);
        expect(ex.level, 'Pemula', reason: t.id);
        expect(ex.code.toLowerCase(), contains('hello'), reason: t.id);
        expect(ex.runCommand, expectedRun[t.id], reason: t.id);
        expect(ex.explain, isNotEmpty, reason: t.id);
        expect(ex.steps, isNotEmpty, reason: t.id);
        expect(exampleDone(t, ex), isFalse, reason: t.id);
        await setExampleDone(t, ex, true);
        expect(exampleDone(t, ex), isTrue, reason: t.id);
        expect(Progress.prefs.getBool('hello_${t.id}'), isTrue, reason: t.id);
        await setExampleDone(t, ex, false);
      }
      // Kode khas tiap bahasa tidak tertukar.
      expect(helloExample(tracks[0])!.code, 'print("Hello, World!")');
      expect(helloExample(tracks[1])!.code, contains("Text('Hello, World!')"));
      expect(helloExample(tracks[2])!.code, contains('System.out.println'));
      expect(helloExample(tracks[3])!.code, 'console.log("Hello, World!");');
      expect(
        helloExample(tracks[4])!.code,
        contains('println!("Hello, world!")'),
      );
    },
  );

  test(
    'tangga 2 ada di semua track, kode + run benar, selesai persisten',
    () async {
      const expected = {
        'python': ('struk-belanja', 'python struk.py', 'Rp12200'),
        'flutter': ('kartu-profil', 'flutter run', 'Sapa Saya'),
        'java': (
          'kalkulator-nilai',
          'javac KalkulatorNilai.java && java KalkulatorNilai',
          'Huruf: B',
        ),
        'javascript': (
          'struk-belanja-web',
          'Buka index.html di browser',
          'bayar Rp37800',
        ),
        'rust': ('konverter-suhu', 'cargo run', '212°F = 100.0°C'),
        'blood': (
          'sapa-hitung',
          'blood check && blood test && blood run',
          'Struk Blood siap!',
        ),
      };
      for (final t in tracks) {
        final list = examplesFor(t);
        expect(list.length, 6, reason: t.id);
        expect(list.map((e) => e.step).toList(), [
          1,
          2,
          3,
          4,
          5,
          6,
        ], reason: t.id);
        final ex = list[1];
        expect(ex.id, expected[t.id]!.$1, reason: t.id);
        expect(ex.level, 'Pemula+', reason: t.id);
        expect(ex.badge, 'TANGGA 2', reason: t.id);
        expect(ex.runCommand, expected[t.id]!.$2, reason: t.id);
        expect(ex.expected, contains(expected[t.id]!.$3), reason: t.id);
        expect(ex.summary, isNotEmpty, reason: t.id);
        expect(ex.explain.length, greaterThanOrEqualTo(4), reason: t.id);
        expect(ex.steps, isNotEmpty, reason: t.id);
        expect(ex.challenge, isNotEmpty, reason: t.id);
        // Status selesai per contoh, key terpisah dari Hello World.
        expect(exampleDone(t, ex), isFalse, reason: t.id);
        await setExampleDone(t, ex, true);
        expect(exampleDone(t, ex), isTrue, reason: t.id);
        expect(
          Progress.prefs.getBool('${ex.id}_${t.id}'),
          isTrue,
          reason: t.id,
        );
        await setExampleDone(t, ex, false);
      }
      // Isi khas tiap bahasa tidak tertukar.
      final byId = {for (final t in tracks) t.id: examplesFor(t)[1]};
      expect(byId['python']!.code, contains('diskon = total * 10 // 100'));
      expect(byId['python']!.code, contains('f"Kembalian: Rp{kembalian}"'));
      expect(byId['flutter']!.code, contains('class ProfileCard'));
      expect(byId['flutter']!.code, contains('CircleAvatar'));
      expect(byId['flutter']!.code, contains('showSnackBar'));
      expect(byId['java']!.code, contains('else if (nilai >= 80)'));
      expect(byId['java']!.code, contains('nilai >= 70 ? "Lulus"'));
      expect(byId['javascript']!.code, contains('id="struk"'));
      expect(
        byId['javascript']!.code,
        contains('document.getElementById("struk")'),
      );
      expect(byId['javascript']!.code, contains(r'bayar Rp${bayar}'));
      expect(byId['rust']!.code, contains('fn celsius_ke_fahrenheit'));
      expect(byId['rust']!.code, contains('fn fahrenheit_ke_celsius'));
      expect(byId['rust']!.code, contains('while celsius <= 100'));
    },
  );

  test(
    'tangga 3 ada di semua track, kode + run benar, selesai persisten',
    () async {
      const expected = {
        'python': ('tebak-angka', 'python tebak.py', 'Benar! Angkanya 82'),
        'flutter': ('penghitung-tap', 'flutter run', 'berubah oranye'),
        'java': (
          'kasir-sederhana',
          'javac KasirSederhana.java && java KasirSederhana',
          'Total bayar: Rp35000',
        ),
        'javascript': (
          'tombol-penghitung',
          'Buka index.html di browser',
          'berwarna oranye',
        ),
        'rust': ('tebak-angka', 'cargo run', 'Masukkan angka ya!'),
        'blood': (
          'nilai-kuartal',
          'blood check && blood test && blood run',
          'Nilai dan kuartal siap dicek!',
        ),
      };
      for (final t in tracks) {
        final list = examplesFor(t);
        expect(list.length, 6, reason: t.id);
        expect(list.map((e) => e.step).toList(), [
          1,
          2,
          3,
          4,
          5,
          6,
        ], reason: t.id);
        final ex = list[2];
        expect(ex.id, expected[t.id]!.$1, reason: t.id);
        expect(ex.level, 'Menengah', reason: t.id);
        expect(ex.badge, 'TANGGA 3', reason: t.id);
        expect(ex.runCommand, expected[t.id]!.$2, reason: t.id);
        expect(ex.expected, contains(expected[t.id]!.$3), reason: t.id);
        expect(ex.summary, isNotEmpty, reason: t.id);
        expect(ex.explain.length, greaterThanOrEqualTo(4), reason: t.id);
        expect(ex.steps, isNotEmpty, reason: t.id);
        expect(ex.challenge, isNotEmpty, reason: t.id);
        // Status selesai per contoh, key terpisah dari tangga sebelumnya.
        expect(exampleDone(t, ex), isFalse, reason: t.id);
        await setExampleDone(t, ex, true);
        expect(exampleDone(t, ex), isTrue, reason: t.id);
        expect(
          Progress.prefs.getBool('${ex.id}_${t.id}'),
          isTrue,
          reason: t.id,
        );
        await setExampleDone(t, ex, false);
      }
      // Isi khas tiap bahasa tidak tertukar.
      final byId = {for (final t in tracks) t.id: examplesFor(t)[2]};
      expect(byId['python']!.code, contains('random.randint(1, 100)'));
      expect(byId['python']!.code, contains('while True:'));
      expect(byId['python']!.code, contains('int(input("Tebakanmu: "))'));
      expect(byId['flutter']!.code, contains('class PenghitungTap'));
      expect(byId['flutter']!.code, contains('StatefulWidget'));
      expect(byId['flutter']!.code, contains('setState(() {'));
      expect(byId['flutter']!.code, contains('angka >= 10 ? Colors.orange'));
      expect(byId['java']!.code, contains('new Scanner(System.in)'));
      expect(byId['java']!.code, contains('input.nextInt()'));
      expect(byId['java']!.code, contains('if (harga == 0)'));
      expect(byId['javascript']!.code, contains('id="tambah"'));
      expect(byId['javascript']!.code, contains('addEventListener("click"'));
      expect(byId['javascript']!.code, contains('angka >= 10 ? "orange"'));
      expect(byId['rust']!.code, contains('Ordering::Less'));
      expect(byId['rust']!.code, contains('masukan.trim().parse()'));
      expect(byId['rust']!.code, contains('nanos % 100 + 1'));
      // Tanpa crate eksternal: tidak ada rand.
      expect(byId['rust']!.code, isNot(contains('rand::')));
    },
  );

  test(
    'tangga 4-6 lengkap di semua track, kode + run benar, selesai persisten',
    () async {
      const expected = {
        'python': [
          ('daftar-belanja', 'python daftar.py', 'Total: Rp27000'),
          ('kasir-warung', 'python kasir.py', 'Total bayar: Rp29000'),
          ('pengelola-nilai', 'python nilai.py', 'Rata-rata: 75.2'),
        ],
        'flutter': [
          ('daftar-menu', 'flutter run', 'Harga: Rp18000'),
          ('form-sederhana', 'flutter run', 'Nama tidak boleh kosong'),
          ('aplikasi-catatan', 'flutter run', 'Belum ada catatan'),
        ],
        'java': [
          (
            'daftar-nama',
            'javac DaftarNama.java && java DaftarNama',
            'Nama berawalan A: 2',
          ),
          (
            'rekening-bank',
            'javac RekeningBank.java && java RekeningBank',
            'Saldo akhir: Rp120000',
          ),
          (
            'perpustakaan-mini',
            'javac PerpustakaanMini.java && java PerpustakaanMini',
            'Algoritma Dasar dikembalikan',
          ),
        ],
        'javascript': [
          ('daftar-tugas', 'Buka index.html di browser', 'Beli kopi'),
          ('data-json', 'Buka index.html di browser', 'Kopi - Rp15000'),
          ('pencari-cuaca', 'Buka index.html di browser', '31°C'),
        ],
        'rust': [
          ('daftar-belanja', 'cargo run', 'Total: Rp37300.75'),
          ('struct-produk', 'cargo run', 'Sisa stok 0'),
          ('pengelola-inventaris', 'cargo run', 'stok menipis'),
        ],
        'blood': [
          (
            'tabel-jumlah',
            'blood check && blood test && blood run',
            'Tabel jumlah siap!',
          ),
          (
            'struct-produk',
            'blood check && blood test && blood run',
            'Struct produk siap!',
          ),
          (
            'pengelola-tugas',
            'blood check && blood test && blood run',
            'Pengelola tugas Blood siap!',
          ),
        ],
      };
      const levels = ['Menengah+', 'Lanjutan', 'Proyek Mini'];
      for (final t in tracks) {
        final list = examplesFor(t);
        expect(list.length, 6, reason: t.id);
        expect(list.map((e) => e.step).toList(), [
          1,
          2,
          3,
          4,
          5,
          6,
        ], reason: t.id);
        for (var i = 0; i < 3; i++) {
          final ex = list[3 + i];
          expect(ex.id, expected[t.id]![i].$1, reason: t.id);
          expect(ex.level, levels[i], reason: t.id);
          expect(ex.badge, 'TANGGA ${4 + i}', reason: t.id);
          expect(ex.runCommand, expected[t.id]![i].$2, reason: t.id);
          expect(ex.expected, contains(expected[t.id]![i].$3), reason: t.id);
          expect(ex.summary, isNotEmpty, reason: t.id);
          expect(ex.explain.length, greaterThanOrEqualTo(4), reason: t.id);
          expect(ex.steps, isNotEmpty, reason: t.id);
          expect(ex.challenge, isNotEmpty, reason: t.id);
          expect(exampleDone(t, ex), isFalse, reason: '${t.id} ${ex.id}');
          await setExampleDone(t, ex, true);
          expect(exampleDone(t, ex), isTrue, reason: '${t.id} ${ex.id}');
          expect(
            Progress.prefs.getBool('${ex.id}_${t.id}'),
            isTrue,
            reason: '${t.id} ${ex.id}',
          );
          await setExampleDone(t, ex, false);
        }
      }
      // Isi khas tiap bahasa tidak tertukar.
      CodeExample ex(String track, int step) =>
          examplesFor(tracks.firstWhere((t) => t.id == track))[step - 1];
      expect(ex('python', 4).code, contains('enumerate(belanja, start=1)'));
      expect(ex('python', 5).code, contains('def cetak_struk(pesanan)'));
      expect(ex('python', 6).code, contains('rata_rata = total / len(siswa)'));
      expect(ex('flutter', 4).code, contains('ListView.builder'));
      expect(ex('flutter', 4).code, contains('Navigator.push'));
      expect(ex('flutter', 5).code, contains('TextFormField'));
      expect(ex('flutter', 5).code, contains('Nama tidak boleh kosong'));
      expect(ex('flutter', 6).code, contains('_catatan.removeAt(i)'));
      expect(ex('java', 4).code, contains('equalsIgnoreCase'));
      expect(ex('java', 5).code, contains('class Rekening'));
      expect(ex('java', 6).code, contains('ArrayList<Buku>'));
      expect(ex('javascript', 4).code, contains('tugas.splice(i, 1)'));
      expect(ex('javascript', 5).code, contains('JSON.parse(teksJson)'));
      expect(ex('javascript', 5).code, contains('JSON.stringify(murah)'));
      expect(ex('javascript', 6).code, contains('dataCuaca[kota]'));
      expect(ex('rust', 4).code, contains('Vec<(&str, f64)>'));
      expect(ex('rust', 5).code, contains('impl Produk'));
      expect(ex('rust', 6).code, contains('stok menipis'));
      expect(ex('blood', 1).code, contains('namespace hello'));
      expect(ex('blood', 5).code, contains('@derive(std.Json, Eq, Show)'));
      expect(ex('blood', 6).code, contains('hitung_selesai'));
    },
  );

  test('track Blood lengkap 10/6/12/6, pre-alpha terlabel, terpisah', () {
    final blood = tracks.firstWhere((t) => t.id == 'blood');
    expect(blood.lessons.length, 10);
    expect(blood.bugs.length, 6);
    expect(blood.cards.length, 12);
    final list = examplesFor(blood);
    expect(list.length, 6);
    expect(list.map((e) => e.step).toList(), [1, 2, 3, 4, 5, 6]);
    expect(blood.tagline, contains('PRE-ALPHA'));
    expect(blood.lessons.first.concept, contains('pre-alpha'));
    expect(blood.setupSteps.first, contains('pre-alpha'));
    // Pemisahan total: materi Blood tidak muncul di track lain.
    for (final t in tracks.where((t) => t.id != 'blood')) {
      for (final l in t.lessons) {
        expect(l.code, isNot(contains('namespace hello')), reason: t.id);
      }
    }
    // Total materi 6 track.
    expect(tracks.fold<int>(0, (a, t) => a + t.lessons.length), 60);
    expect(tracks.fold<int>(0, (a, t) => a + t.bugs.length), 36);
    expect(tracks.fold<int>(0, (a, t) => a + t.cards.length), 72);
  });
}
