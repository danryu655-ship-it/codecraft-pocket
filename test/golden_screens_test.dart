import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:codecraft_pocket/data.dart';
import 'package:codecraft_pocket/main.dart';

Future<void> _loadFonts() async {
  final home = Platform.environment['HOME']!;
  final fontsDir = '$home/flutter/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(
        File('$fontsDir/$f').readAsBytes().then((b) => ByteData.view(b.buffer)),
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
  final mono = FontLoader('monospace');
  mono.addFont(
    File('/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf')
        .readAsBytes()
        .then((b) => ByteData.view(b.buffer)),
  );
  await mono.load();
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    SharedPreferences.setMockInitialValues({
      'streak': 7,
      'profile_name': 'Danryu',
      'profile_title': 'Calon Developer',
      'profile_uid': 'CCP-R3YY7K',
      'done_python': ['py1', 'py2', 'py3', 'py4', 'py5', 'py6'],
      'quiz_python': ['py1', 'py2', 'py3', 'py4', 'py5', 'py6'],
      'bugs_python': ['pyb1', 'pyb2', 'pyb3', 'pyb4'],
      'done_flutter': ['fl1', 'fl2', 'fl3', 'fl4'],
      'quiz_flutter': ['fl1', 'fl2', 'fl3', 'fl4'],
      'bugs_flutter': ['flb1', 'flb2'],
      'done_java': ['jv1', 'jv2'],
      'quiz_java': ['jv1', 'jv2'],
      'bugs_java': ['jvb1'],
      'done_javascript': ['js1'],
      'quiz_javascript': ['js1'],
      'done_rust': ['rs1'],
    });
    await Progress.init();
  });

  Future<void> pumpPhone(
    WidgetTester tester,
    Widget home, {
    bool dark = false,
  }) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Roboto',
          brightness: dark ? Brightness.dark : Brightness.light,
          scaffoldBackgroundColor: dark
              ? const Color(0xFF071E29)
              : const Color(0xFFF7FAFB),
          colorScheme: ColorScheme.fromSeed(
            seedColor: teal,
            brightness: dark ? Brightness.dark : Brightness.light,
          ),
        ),
        home: home,
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('golden Track Picker', (tester) async {
    await pumpPhone(tester, const HomeShell());
    await expectLater(
      find.byType(HomeShell),
      matchesGoldenFile('goldens/track_picker.png'),
    );
  });

  testWidgets('golden Track Picker gelap', (tester) async {
    await pumpPhone(tester, const HomeShell(), dark: true);
    await expectLater(
      find.byType(HomeShell),
      matchesGoldenFile('goldens/track_picker_dark.png'),
    );
  });

  testWidgets('golden Lesson Flutter', (tester) async {
    final flutter = tracks.firstWhere((t) => t.id == 'flutter');
    await pumpPhone(tester, TrackShell(track: flutter, initialLesson: 4));
    expect(find.text('Widget Dasar'), findsOneWidget);
    expect(find.text('Container'), findsWidgets);
    await tester.tap(find.text('Container').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('kotak serbaguna'), findsOneWidget);
    await tester.tap(find.text('Pengenalan'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(TrackShell),
      matchesGoldenFile('goldens/lesson.png'),
    );
  });

  testWidgets('golden Profil switch', (tester) async {
    await pumpPhone(tester, const HomeShell());
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsNWidgets(3));
    expect(find.text('UID CCP-R3YY7K'), findsOneWidget);
    expect(find.text('Edit Profil'), findsOneWidget);
    await expectLater(
      find.byType(HomeShell),
      matchesGoldenFile('goldens/profil.png'),
    );
  });

  testWidgets('golden Bug Lab', (tester) async {
    final flutter = tracks.firstWhere((t) => t.id == 'flutter');
    await pumpPhone(
      tester,
      TrackShell(track: flutter, initialTab: 2, initialBug: 4),
    );
    // Pilih jawaban salah (A) lalu periksa, seperti keadaan di gambar konsep.
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tidak ada'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Periksa Jawaban'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Periksa Jawaban'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 900));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(TrackShell),
      matchesGoldenFile('goldens/bug_lab.png'),
    );
  });

  testWidgets('golden Splash', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
        home: const BootPage(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Belajar Dimanapun'), findsOneWidget);
    await expectLater(
      find.byType(BootPage),
      matchesGoldenFile('goldens/splash.png'),
    );
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('golden Hello World Flutter', (tester) async {
    final flutter = tracks.firstWhere((t) => t.id == 'flutter');
    await pumpPhone(tester, TrackShell(track: flutter));
    expect(find.text('Proyek Pertama: Hello World'), findsOneWidget);
    expect(find.text('MULAI DARI SINI'), findsOneWidget);
    await tester.tap(find.text('Buka Proyek →').first);
    await tester.pumpAndSettle();
    expect(find.text('Kode proyek'), findsOneWidget);
    expect(find.text('main.dart'), findsOneWidget);
    await expectLater(
      find.byType(TrackShell),
      matchesGoldenFile('goldens/hello_world.png'),
    );
  });

  testWidgets('golden Tangga 2 Python dari kartu Belajar', (tester) async {
    final python = tracks.firstWhere((t) => t.id == 'python');
    await pumpPhone(tester, TrackShell(track: python));
    // Kartu contoh berurutan: Hello World dulu, lalu tangga 2.
    expect(find.text('Proyek Pertama: Hello World'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Tangga 2: Struk Belanja'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Tangga 2: Struk Belanja'), findsOneWidget);
    expect(find.text('TANGGA 2'), findsOneWidget);
    expect(find.text('Pemula+'), findsOneWidget);
    final tangga2Card = find.ancestor(
      of: find.text('Tangga 2: Struk Belanja'),
      matching: find.byType(SoftCard),
    );
    await tester.ensureVisible(tangga2Card);
    await tester.pumpAndSettle();
    await tester.tap(tangga2Card);
    await tester.pumpAndSettle();
    expect(find.text('Tangga 2: Struk Belanja'), findsOneWidget);
    expect(find.text('struk.py'), findsOneWidget);
    expect(find.textContaining('harga_kopi = 15000'), findsOneWidget);
    await expectLater(
      find.byType(TrackShell),
      matchesGoldenFile('goldens/tangga2_python.png'),
    );
    // Tandai selesai persisten per contoh.
    await tester.scrollUntilVisible(
      find.text('Tandai selesai'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai selesai'));
    await tester.pumpAndSettle();
    expect(Progress.prefs.getBool('struk-belanja_python'), isTrue);
    expect(find.text('Sudah selesai ✓'), findsOneWidget);
    await setExampleDone(python, examplesFor(python)[1], false);
  });

  testWidgets('golden Tangga 3 Python dari kartu Belajar', (tester) async {
    final python = tracks.firstWhere((t) => t.id == 'python');
    await pumpPhone(tester, TrackShell(track: python));
    // Kartu contoh berurutan: Hello World, tangga 2, lalu tangga 3.
    await tester.scrollUntilVisible(
      find.text('Tangga 3: Tebak Angka'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Tangga 3: Tebak Angka'), findsOneWidget);
    expect(find.text('TANGGA 3'), findsOneWidget);
    expect(find.text('Menengah'), findsOneWidget);
    final tangga3Card = find.ancestor(
      of: find.text('Tangga 3: Tebak Angka'),
      matching: find.byType(SoftCard),
    );
    await tester.ensureVisible(tangga3Card);
    await tester.pumpAndSettle();
    await tester.tap(tangga3Card);
    await tester.pumpAndSettle();
    expect(find.text('Tangga 3: Tebak Angka'), findsOneWidget);
    expect(find.text('tebak.py'), findsOneWidget);
    expect(
      find.textContaining('rahasia = random.randint(1, 100)'),
      findsOneWidget,
    );
    await expectLater(
      find.byType(TrackShell),
      matchesGoldenFile('goldens/tangga3_python.png'),
    );
    // Tandai selesai persisten per contoh.
    await tester.scrollUntilVisible(
      find.text('Tandai selesai'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai selesai'));
    await tester.pumpAndSettle();
    expect(Progress.prefs.getBool('tebak-angka_python'), isTrue);
    expect(find.text('Sudah selesai ✓'), findsOneWidget);
    await setExampleDone(python, examplesFor(python)[2], false);
  });

  testWidgets('golden Daftar Contoh Coding Python tangga 1-6', (tester) async {
    final python = tracks.firstWhere((t) => t.id == 'python');
    await pumpPhone(tester, TrackShell(track: python));
    expect(find.text('Contoh Coding — Tangga 1–6'), findsOneWidget);
    expect(find.text('0 dari 6 selesai'), findsOneWidget);
    await expectLater(
      find.byType(TrackShell),
      matchesGoldenFile('goldens/contoh_python.png'),
    );
  });

  testWidgets('golden Proyek Mini Python tangga 6 dari kartu Belajar', (
    tester,
  ) async {
    final python = tracks.firstWhere((t) => t.id == 'python');
    await pumpPhone(tester, TrackShell(track: python));
    await tester.scrollUntilVisible(
      find.text('Proyek Mini: Pengelola Nilai Kelas'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('TANGGA 6'), findsOneWidget);
    expect(find.text('Proyek Mini'), findsOneWidget);
    final card = find.ancestor(
      of: find.text('Proyek Mini: Pengelola Nilai Kelas'),
      matching: find.byType(SoftCard),
    );
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.text('nilai.py'), findsOneWidget);
    expect(
      find.textContaining('rata_rata = total / len(siswa)'),
      findsOneWidget,
    );
    await expectLater(
      find.byType(TrackShell),
      matchesGoldenFile('goldens/tangga6_python.png'),
    );
    await tester.scrollUntilVisible(
      find.text('Tandai selesai'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai selesai'));
    await tester.pumpAndSettle();
    expect(Progress.prefs.getBool('pengelola-nilai_python'), isTrue);
    await setExampleDone(python, examplesFor(python)[5], false);
  });

  testWidgets('golden Kartu Track Blood + Lesson pertama', (tester) async {
    await pumpPhone(tester, const HomeShell());
    await tester.scrollUntilVisible(
      find.text('Blood'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Blood'), findsOneWidget);
    expect(find.textContaining('Pre-alpha'), findsOneWidget);
    await expectLater(
      find.byType(HomeShell),
      matchesGoldenFile('goldens/track_blood.png'),
    );
    final blood = tracks.firstWhere((t) => t.id == 'blood');
    await pumpPhone(tester, TrackShell(track: blood));
    expect(find.text('Contoh Coding — Tangga 1–6'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Apa itu Blood?'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Apa itu Blood?').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('pre-alpha'), findsWidgets);
    await expectLater(
      find.byType(TrackShell),
      matchesGoldenFile('goldens/lesson_blood.png'),
    );
  });
}
