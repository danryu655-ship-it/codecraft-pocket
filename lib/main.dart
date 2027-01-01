import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'data.dart';

final settingsTick = ValueNotifier<int>(0);
bool get isEn => Progress.ready && Progress.prefs.getString('lang') == 'en';
String tr(String id, String en) => isEn ? en : id;

// ---------- Palet konsep ----------
const navy = Color(0xFF0B2B3A);
const teal = Color(0xFF00A9CE);
const teal2 = Color(0xFF00C2A8);
const ctaGradient = LinearGradient(colors: [teal, teal2]);

class Pal {
  final bool dark;
  const Pal(this.dark);
  factory Pal.of(BuildContext c) =>
      Pal(Theme.of(c).brightness == Brightness.dark);
  Color get ink => dark ? const Color(0xFFEAF4F7) : navy;
  Color get sub => dark ? const Color(0xFF9DB8C2) : const Color(0xFF5B7683);
  Color get card => dark ? const Color(0xFF0E2E3E) : Colors.white;
  Color get line => dark ? const Color(0xFF1D4356) : const Color(0xFFE3EEF2);
  Color get chipBg => dark ? const Color(0xFF123A4D) : const Color(0xFFE1F3F8);
  Color get trackBg => dark ? const Color(0xFF1D4356) : const Color(0xFFE8F0F3);
}

TextStyle ts(BuildContext c, double size, FontWeight w, [Color? color]) =>
    TextStyle(
      fontFamily: 'Roboto',
      fontSize: size,
      fontWeight: w,
      color: color ?? Pal.of(c).ink,
      height: 1.25,
    );

// ---------- Identitas visual per track (sesuai gambar konsep) ----------
Color trackColor(Track t) => switch (t.id) {
  'python' => const Color(0xFF1E88E5),
  'flutter' => const Color(0xFF00A9CE),
  'java' => const Color(0xFFF57C00),
  'javascript' => const Color(0xFFF9C51C),
  'rust' => const Color(0xFFE64A19),
  'blood' => const Color(0xFFC62828),
  _ => Color(t.colorValue),
};

LinearGradient trackGradient(Track t) => switch (t.id) {
  'python' => const LinearGradient(
    colors: [Color(0xFF42A5F5), Color(0xFF1565C0)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  ),
  'flutter' => const LinearGradient(
    colors: [Color(0xFF29D3EE), Color(0xFF0288C7)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  ),
  'java' => const LinearGradient(
    colors: [Color(0xFFFFA726), Color(0xFFF4511E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  ),
  'javascript' => const LinearGradient(
    colors: [Color(0xFFFFE14D), Color(0xFFF9B81C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  ),
  'rust' => const LinearGradient(
    colors: [Color(0xFFFF7043), Color(0xFFBF360C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  ),
  // Blood: kotak gelap, tetes darah merah menyala di atasnya.
  'blood' => const LinearGradient(
    colors: [Color(0xFF2B0A0A), Color(0xFF12060A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  ),
  _ => LinearGradient(colors: [Color(t.colorValue), Color(t.colorValue)]),
};

String displayName(Track t) => t.id == 'flutter' ? 'Dart / Flutter' : t.name;
String shortName(Track t) => t.id == 'flutter' ? 'Flutter' : t.name;
String displayTagline(Track t) => switch (t.id) {
  'python' => tr('Dasar & Automation', 'Basics to Automation'),
  'flutter' => tr('Aplikasi mobile', 'Build mobile apps'),
  'java' => tr('OOP & Desktop', 'OOP & Desktop Apps'),
  'javascript' => tr('Web Interaktif', 'Interactive Web'),
  'rust' => tr('Sistem & Performa', 'Systems & Performance'),
  'blood' => tr('Baru · Pre-alpha ⚠', 'New · Pre-alpha ⚠'),
  _ => t.tagline,
};
String fileName(Track t) => switch (t.id) {
  'python' => 'main.py',
  'flutter' => 'main.dart',
  'java' => 'Main.java',
  'javascript' => 'main.js',
  'rust' => 'main.rs',
  'blood' => 'main.blood',
  _ => 'main.txt',
};
int materiCount(Track t) => t.lessons.length + t.bugs.length + t.cards.length;
(int, int) trackCounts(Track t) {
  final done = Progress.set('done_${t.id}').length;
  final quiz = Progress.set('quiz_${t.id}').length;
  final bugs = Progress.set('bugs_${t.id}').length;
  return (done + quiz + bugs, t.lessons.length * 2 + t.bugs.length);
}

double trackFraction(Track t) {
  final (a, b) = trackCounts(t);
  return b == 0 ? 0 : a / b;
}

void main() => runApp(const CodeCraftApp());

class Progress {
  static late SharedPreferences prefs;
  static bool ready = false;
  static Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    await Profile.ensureUid();
    ready = true;
    settingsTick.value++;
  }

  static Set<String> set(String key) =>
      (prefs.getStringList(key) ?? []).toSet();
  static Future<void> saveSet(String key, Set<String> v) =>
      prefs.setStringList(key, v.toList());
  static int get streak => prefs.getInt('streak') ?? 0;
  static Future<void> touchStreak() async {
    final today = DateTime.now();
    final todayKey = '${today.year}-${today.month}-${today.day}';
    final last = prefs.getString('lastDay');
    if (last == todayKey) return;
    final y = today.subtract(const Duration(days: 1));
    final yKey = '${y.year}-${y.month}-${y.day}';
    await prefs.setInt('streak', last == yKey ? streak + 1 : 1);
    await prefs.setString('lastDay', todayKey);
  }
}

/// Profil pengguna lokal (tanpa login/akun server).
/// Nama/status/warna bisa diedit; UID dibuat sekali dan tidak berubah
/// saat profil diedit. Hapus data/reinstall total = UID baru.
class Profile {
  static const colors = <Color>[
    Color(0xFF00A9CE), // teal
    Color(0xFF1E88E5), // biru
    Color(0xFFF57C00), // oranye
    Color(0xFFF9C51C), // kuning
    Color(0xFFE53935), // merah
    Color(0xFF8E24AA), // ungu
    Color(0xFF43A047), // hijau
  ];

  static String get name {
    final v = Progress.prefs.getString('profile_name')?.trim() ?? '';
    return v.isEmpty ? 'Danryu' : v;
  }

  static String get title {
    final v = Progress.prefs.getString('profile_title')?.trim() ?? '';
    return v.isEmpty ? tr('Calon Developer', 'Future Developer') : v;
  }

  static int get colorIndex {
    final v = Progress.prefs.getInt('profile_color') ?? 0;
    return v.clamp(0, colors.length - 1);
  }

  static Color get color => colors[colorIndex];

  static String get initial {
    final n = name.trim();
    return n.isEmpty ? 'D' : n[0].toUpperCase();
  }

  static final _uidPattern = RegExp(r'^CCP-[A-HJ-NP-Z2-9]{6}$');

  static bool isValidUid(String? v) => v != null && _uidPattern.hasMatch(v);

  /// Buat UID baru `CCP-XXXXXX` tanpa karakter ambigu 0/O/1/I.
  static String generateUid([math.Random? random]) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = random ?? math.Random.secure();
    final code = List.generate(
      6,
      (_) => alphabet[r.nextInt(alphabet.length)],
    ).join();
    return 'CCP-$code';
  }

  /// Ambil UID tersimpan; buat + simpan sekali bila belum ada/tidak valid.
  static Future<String> ensureUid() async {
    final existing = Progress.prefs.getString('profile_uid');
    if (isValidUid(existing)) return existing!;
    final uid = generateUid();
    await Progress.prefs.setString('profile_uid', uid);
    return uid;
  }

  static String get uid => Progress.prefs.getString('profile_uid') ?? '';

  static Future<void> save({
    required String name,
    required String title,
    required int colorIndex,
  }) async {
    await Progress.prefs.setString('profile_name', name.trim());
    await Progress.prefs.setString('profile_title', title.trim());
    await Progress.prefs.setInt(
      'profile_color',
      colorIndex.clamp(0, colors.length - 1),
    );
    settingsTick.value++;
  }
}

class CodeCraftApp extends StatelessWidget {
  const CodeCraftApp({super.key});
  ThemeData _theme(Brightness b) {
    final dark = b == Brightness.dark;
    return ThemeData(
      brightness: b,
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: teal,
        brightness: b,
        primary: teal,
        surface: dark ? const Color(0xFF0E2E3E) : Colors.white,
      ),
      scaffoldBackgroundColor: dark
          ? const Color(0xFF071E29)
          : const Color(0xFFF7FAFB),
      appBarTheme: AppBarTheme(
        backgroundColor: dark
            ? const Color(0xFF071E29)
            : const Color(0xFFF7FAFB),
        foregroundColor: dark ? const Color(0xFFEAF4F7) : navy,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: settingsTick,
      builder: (context, _, _) => MaterialApp(
        title: 'CodeCraft Pocket',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: Progress.ready
            ? (Progress.prefs.getString('theme') == 'dark'
                  ? ThemeMode.dark
                  : Progress.prefs.getString('theme') == 'light'
                  ? ThemeMode.light
                  : ThemeMode.system)
            : ThemeMode.system,
        home: const BootPage(),
      ),
    );
  }
}

/// Splash in-app 10 detik (keputusan user) dengan efek loading;
/// init profil/UID/progres jalan di belakangnya, ketuk untuk lewati
/// setelah init selesai.
const splashDuration = Duration(seconds: 10);

class BootPage extends StatefulWidget {
  const BootPage({super.key});
  @override
  State<BootPage> createState() => _BootPageState();
}

class _BootPageState extends State<BootPage> {
  bool _initDone = false;
  bool _skipRequested = false;
  bool _done = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    Progress.init().then((_) async {
      await Progress.touchStreak();
      _initDone = true;
      if (_skipRequested || _timer?.isActive == false) _finish();
    });
    _timer = Timer(splashDuration, () {
      if (_initDone) _finish();
    });
  }

  void _finish() {
    if (_done || !mounted) return;
    _timer?.cancel();
    setState(() => _done = true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: _done
          ? const HomeShell(key: ValueKey('home'))
          : SplashScreen(
              key: const ValueKey('splash'),
              onSkip: () {
                _skipRequested = true;
                if (_initDone) _finish();
              },
            ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  final VoidCallback onSkip;
  const SplashScreen({super.key, required this.onSkip});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _progress;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(vsync: this, duration: splashDuration)
      ..forward();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _progress.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messages = [
      tr('Menyiapkan track belajar…', 'Preparing learning tracks…'),
      tr('Memuat progresmu…', 'Loading your progress…'),
      tr(
        'Tips: belajar 5 menit tiap hari lebih kuat dari maraton semalam.',
        'Tip: 5 minutes a day beats an all-night marathon.',
      ),
      tr('Bug Lab sedang menantangmu…', 'Bug Lab is waiting for you…'),
      tr('Hampir siap…', 'Almost ready…'),
    ];
    return Scaffold(
      body: GestureDetector(
        onTap: widget.onSkip,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF041A24), Color(0xFF0B2B3A), Color(0xFF064E5E)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: AnimatedBuilder(
              animation: Listenable.merge([_progress, _pulse]),
              builder: (context, _) {
                final t = _progress.value;
                final intro = Curves.easeOutBack.transform(
                  (t * splashDuration.inSeconds / 0.8).clamp(0.0, 1.0),
                );
                final msgIndex = (t * messages.length).floor().clamp(
                  0,
                  messages.length - 1,
                );
                return Column(
                  children: [
                    const Spacer(flex: 3),
                    Opacity(
                      opacity: intro.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: 0.82 + 0.18 * intro,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 172,
                              height: 172,
                              child: CircularProgressIndicator(
                                value: t,
                                strokeWidth: 5,
                                color: teal2,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.14,
                                ),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(34),
                                boxShadow: [
                                  BoxShadow(
                                    color: teal.withValues(
                                      alpha: 0.35 + 0.3 * _pulse.value,
                                    ),
                                    blurRadius: 34 + 18 * _pulse.value,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(34),
                                child: Image.asset(
                                  'assets/icon.png',
                                  width: 128,
                                  height: 128,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 31,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                        children: [
                          TextSpan(text: 'CodeCraft '),
                          TextSpan(
                            text: 'Pocket',
                            style: TextStyle(color: Color(0xFF29D3EE)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr('Belajar Dimanapun', 'Learn Anywhere'),
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                    const Spacer(flex: 2),
                    SizedBox(
                      width: 230,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: Container(
                          height: 7,
                          color: Colors.white.withValues(alpha: 0.14),
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: t.clamp(0.0, 1.0),
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: ctaGradient,
                                borderRadius: BorderRadius.all(
                                  Radius.circular(99),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 36),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        child: Text(
                          messages[msgIndex],
                          key: ValueKey(msgIndex),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 34),
                    Text(
                      tr('Ketuk untuk lewati', 'Tap to skip'),
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                    const SizedBox(height: 26),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- Komponen bersama ----------
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.borderColor,
  });
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor ?? p.line),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: p.dark ? 0.25 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return box;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: box,
    );
  }
}

class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const GradientButton({super.key, required this.label, this.onPressed});
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: enabled ? ctaGradient : null,
          color: enabled ? null : const Color(0xFFB9CBD3),
          borderRadius: BorderRadius.circular(16),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: teal.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Roboto',
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward, color: Colors.white, size: 19),
          ],
        ),
      ),
    );
  }
}

class ProgressRing extends StatelessWidget {
  final double fraction;
  final double size;
  final Color color;
  const ProgressRing({
    super.key,
    required this.fraction,
    this.size = 64,
    this.color = teal,
  });
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: fraction.clamp(0, 1),
              strokeWidth: 6,
              backgroundColor: p.trackBg,
              valueColor: AlwaysStoppedAnimation(color),
              strokeCap: StrokeCap.round,
            ),
          ),
          Text(
            '${(fraction * 100).round()}%',
            style: ts(context, size * 0.26, FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class ThinProgress extends StatelessWidget {
  final double fraction;
  final Color color;
  const ThinProgress({super.key, required this.fraction, required this.color});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: fraction.clamp(0, 1),
        minHeight: 6,
        backgroundColor: p.trackBg,
        valueColor: AlwaysStoppedAnimation(color),
      ),
    );
  }
}

class TrackIcon extends StatelessWidget {
  final Track track;
  final double size;
  const TrackIcon({super.key, required this.track, this.size = 64});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: trackGradient(track),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: track.id == 'javascript'
          ? Padding(
              padding: EdgeInsets.only(right: size * 0.1, top: size * 0.18),
              child: Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  'JS',
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    color: navy,
                    fontSize: size * 0.42,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
              ),
            )
          : CustomPaint(
              size: Size(size * 0.78, size * 0.78),
              painter: _TrackGlyphPainter(track.id),
            ),
    );
  }
}

/// Ikon khas tiap track digambar vektor sendiri (bukan logo unduhan):
/// Python dua blok biru-kuning, Flutter huruf F berlapis, Java cangkir
/// kopi + uap, Rust roda gigi + R. JavaScript teks JS di kotak kuning.
class _TrackGlyphPainter extends CustomPainter {
  final String id;
  const _TrackGlyphPainter(this.id);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    Offset o(double x, double y) => Offset(x * s, y * s);
    Paint fill(Color c) => Paint()..color = c;
    switch (id) {
      case 'python':
        // Blok bawah kuning, blok atas biru muda, saling mengunci.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromPoints(o(0.40, 0.48), o(0.88, 0.92)),
            Radius.circular(0.16 * s),
          ),
          fill(const Color(0xFFFFD43B)),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromPoints(o(0.12, 0.08), o(0.60, 0.52)),
            Radius.circular(0.16 * s),
          ),
          fill(const Color(0xFF8ED0F2)),
        );
        canvas.drawCircle(o(0.30, 0.25), 0.055 * s, fill(navy));
        canvas.drawCircle(o(0.70, 0.75), 0.055 * s, fill(navy));
      case 'flutter':
        Path fShape(double dx, double dy) {
          final p = Path()
            ..moveTo((0.28 + dx) * s, (0.88 + dy) * s)
            ..lineTo((0.28 + dx) * s, (0.12 + dy) * s)
            ..lineTo((0.84 + dx) * s, (0.12 + dy) * s)
            ..lineTo((0.63 + dx) * s, (0.37 + dy) * s)
            ..lineTo((0.47 + dx) * s, (0.37 + dy) * s)
            ..lineTo((0.47 + dx) * s, (0.50 + dy) * s)
            ..lineTo((0.72 + dx) * s, (0.50 + dy) * s)
            ..lineTo((0.53 + dx) * s, (0.72 + dy) * s)
            ..lineTo((0.47 + dx) * s, (0.72 + dy) * s)
            ..lineTo((0.47 + dx) * s, (0.88 + dy) * s)
            ..close();
          return p;
        }

        canvas.drawPath(fShape(0.07, 0.07), fill(const Color(0xFF01579B)));
        canvas.drawPath(fShape(0, 0), fill(Colors.white));
      case 'java':
        final steam = Paint()
          ..color = Colors.white.withValues(alpha: 0.92)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.055 * s
          ..strokeCap = StrokeCap.round;
        for (final x in [0.36, 0.56]) {
          final p = Path()
            ..moveTo(x * s, 0.34 * s)
            ..quadraticBezierTo((x - 0.07) * s, 0.24 * s, x * s, 0.15 * s)
            ..quadraticBezierTo((x + 0.07) * s, 0.07 * s, x * s, 0.02 * s);
          canvas.drawPath(p, steam);
        }
        final cup = Path()
          ..moveTo(0.16 * s, 0.42 * s)
          ..lineTo(0.70 * s, 0.42 * s)
          ..lineTo(0.64 * s, 0.76 * s)
          ..quadraticBezierTo(0.43 * s, 0.84 * s, 0.22 * s, 0.76 * s)
          ..close();
        canvas.drawPath(cup, fill(Colors.white));
        canvas.drawArc(
          Rect.fromPoints(o(0.66, 0.47), o(0.94, 0.72)),
          -math.pi / 2,
          math.pi,
          false,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.07 * s,
        );
        canvas.drawLine(
          o(0.12, 0.90),
          o(0.78, 0.90),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 0.06 * s
            ..strokeCap = StrokeCap.round,
        );
      case 'rust':
        final center = o(0.5, 0.5);
        final gear = fill(Colors.white);
        for (var i = 0; i < 8; i++) {
          canvas.save();
          canvas.translate(center.dx, center.dy);
          canvas.rotate(i * math.pi / 4);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(0, -0.40 * s),
                width: 0.17 * s,
                height: 0.20 * s,
              ),
              Radius.circular(0.04 * s),
            ),
            gear,
          );
          canvas.restore();
        }
        canvas.drawCircle(center, 0.38 * s, gear);
        canvas.drawCircle(center, 0.27 * s, fill(const Color(0xFFD84315)));
        final tp = TextPainter(
          text: TextSpan(
            text: 'R',
            style: TextStyle(
              fontFamily: 'Roboto',
              color: Colors.white,
              fontSize: 0.42 * s,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
        );
      case 'blood':
        // Tetes darah merah buatan sendiri di kotak gelap.
        final drop = Path()
          ..moveTo(0.5 * s, 0.06 * s)
          ..cubicTo(0.5 * s, 0.06 * s, 0.16 * s, 0.44 * s, 0.16 * s, 0.64 * s)
          ..arcToPoint(
            o(0.84, 0.64),
            radius: Radius.circular(0.34 * s),
            clockwise: false,
          )
          ..cubicTo(0.84 * s, 0.44 * s, 0.5 * s, 0.06 * s, 0.5 * s, 0.06 * s)
          ..close();
        canvas.drawPath(drop, fill(const Color(0xFFE53935)));
        canvas.drawCircle(
          o(0.38, 0.62),
          0.07 * s,
          fill(Colors.white.withValues(alpha: 0.55)),
        );
      default:
        canvas.drawCircle(o(0.5, 0.5), 0.3 * s, fill(Colors.white));
    }
  }

  @override
  bool shouldRepaint(_TrackGlyphPainter old) => old.id != id;
}

class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 44});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B2B3A), Color(0xFF00718F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Text(
        '</>',
        style: TextStyle(
          color: const Color(0xFF2EE6C8),
          fontSize: size * 0.36,
          fontWeight: FontWeight.w900,
          fontFamily: 'monospace',
        ),
      ),
    );
  }
}

class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool dot;
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.dot = false,
  });
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Stack(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.card,
              shape: BoxShape.circle,
              border: Border.all(color: p.line),
            ),
            child: Icon(icon, size: 20, color: p.ink),
          ),
          if (dot)
            Positioned(
              right: 9,
              top: 9,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF7A1A),
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class BottomNav extends StatelessWidget {
  final List<(IconData, String)> items;
  final int index;
  final ValueChanged<int> onTap;
  const BottomNav({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          items[i].$1,
                          size: 24,
                          color: i == index ? teal : p.sub,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          items[i].$2,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: i == index
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: i == index ? teal : p.sub,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- Jendela kode ala konsep ----------
List<TextSpan> highlightCode(String code) {
  const keywords = {
    'import',
    'void',
    'class',
    'extends',
    'return',
    'final',
    'const',
    'var',
    'if',
    'else',
    'for',
    'while',
    'def',
    'print',
    'public',
    'static',
    'int',
    'String',
    'bool',
    'double',
    'let',
    'mut',
    'fn',
    'new',
    'async',
    'await',
    'function',
    'in',
    'of',
    'true',
    'false',
    'null',
    'None',
    'True',
    'False',
    'this',
    'super',
    'override',
    'required',
    'package',
    'use',
    'impl',
    'struct',
    'enum',
    'match',
    'try',
    'catch',
    'throw',
    'throws',
    'private',
    'protected',
    'switch',
    'case',
    'break',
    'continue',
    'do',
    'elif',
    'lambda',
    'from',
    'as',
    'with',
    'pass',
    'raise',
    'yield',
    'typeof',
    'instanceof',
  };
  const base = TextStyle(
    fontFamily: 'monospace',
    fontSize: 13,
    height: 1.55,
    color: Color(0xFFE6F1F5),
  );
  final spans = <TextSpan>[];
  final pattern = RegExp(
    r'''(//[^\n]*|#[^\n]*)|('(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*")|(@\w+)|(\b\d+(?:\.\d+)?\b)|([A-Za-z_]\w*)''',
  );
  var pos = 0;
  for (final m in pattern.allMatches(code)) {
    if (m.start > pos) {
      spans.add(TextSpan(text: code.substring(pos, m.start), style: base));
    }
    final text = m.group(0)!;
    Color? color;
    var italic = false;
    if (m.group(1) != null) {
      color = const Color(0xFF7E97A3);
      italic = true;
    } else if (m.group(2) != null) {
      color = const Color(0xFFFFD479);
    } else if (m.group(3) != null) {
      color = const Color(0xFF2EE6C8);
    } else if (m.group(4) != null) {
      color = const Color(0xFFFF9E64);
    } else if (keywords.contains(text)) {
      color = const Color(0xFFFF7EB6);
    } else if (text.isNotEmpty &&
        text[0].toUpperCase() == text[0] &&
        text[0].toLowerCase() != text[0]) {
      color = const Color(0xFF6FD3E7);
    }
    spans.add(
      TextSpan(
        text: text,
        style: base.copyWith(
          color: color ?? base.color,
          fontStyle: italic ? FontStyle.italic : null,
        ),
      ),
    );
    pos = m.end;
  }
  if (pos < code.length) {
    spans.add(TextSpan(text: code.substring(pos), style: base));
  }
  return spans;
}

class CodeWindow extends StatelessWidget {
  final String code;
  final String file;
  final int? highlightLine; // 1-based, hanya sesudah jawaban dibuka
  final bool showProblemLabel;
  const CodeWindow({
    super.key,
    required this.code,
    required this.file,
    this.highlightLine,
    this.showProblemLabel = false,
  });
  @override
  Widget build(BuildContext context) {
    final lines = code.split('\n');
    Widget dot(Color c) => Container(
      width: 10,
      height: 10,
      margin: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    );
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A2536),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Row(
              children: [
                dot(const Color(0xFFFF5F57)),
                dot(const Color(0xFFFEBC2E)),
                dot(const Color(0xFF28C840)),
                const SizedBox(width: 6),
                Text(
                  file,
                  style: const TextStyle(
                    color: Color(0xFF9DB8C2),
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.open_in_full,
                  size: 14,
                  color: Color(0xFF5B7683),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFF16405A)),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(0, 10, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < lines.length; i++)
                      Container(
                        width: 34,
                        height: 20.15,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 10),
                        color: highlightLine == i + 1
                            ? const Color(0xFF7A1F24)
                            : null,
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: Color(0xFF5B7683),
                          ),
                        ),
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < lines.length; i++)
                      Container(
                        height: 20.15,
                        padding: const EdgeInsets.only(right: 8),
                        color: highlightLine == i + 1
                            ? const Color(0xFF7A1F24)
                            : null,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SelectableText.rich(
                              TextSpan(children: highlightCode(lines[i])),
                            ),
                            if (highlightLine == i + 1 && showProblemLabel) ...[
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFB3261E),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  tr('Baris bermasalah →', 'Problem line →'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (showProblemLabel && highlightLine == null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: const BoxDecoration(
                color: Color(0xFF7A1F24),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(18),
                ),
              ),
              child: Text(
                tr(
                  'Baris bermasalah: lihat penjelasan di bawah →',
                  'Problem line: see the explanation below →',
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------- Kartu opsi A-D ----------
enum OptState { normal, selected, correct, wrong }

class OptionCard extends StatelessWidget {
  final int index;
  final String text;
  final OptState state;
  final VoidCallback? onTap;
  const OptionCard({
    super.key,
    required this.index,
    required this.text,
    required this.state,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final (border, bg, chipBg, chipFg) = switch (state) {
      OptState.normal => (p.line, p.card, p.chipBg, teal),
      OptState.selected => (
        const Color(0xFFF3B8B3),
        p.dark ? const Color(0xFF3A2226) : const Color(0xFFFDECEA),
        const Color(0xFFF8CFCB),
        const Color(0xFFB3261E),
      ),
      OptState.correct => (
        const Color(0xFF8FD6B4),
        p.dark ? const Color(0xFF12352A) : const Color(0xFFE6F7EE),
        const Color(0xFFBDEBD2),
        const Color(0xFF137333),
      ),
      OptState.wrong => (
        const Color(0xFFF3B8B3),
        p.dark ? const Color(0xFF3A2226) : const Color(0xFFFDECEA),
        const Color(0xFFF8CFCB),
        const Color(0xFFB3261E),
      ),
    };
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: border,
            width: state == OptState.normal ? 1 : 1.6,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: chipBg, shape: BoxShape.circle),
              child: Text(
                'ABCD'[index],
                style: TextStyle(
                  color: chipFg,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text, style: ts(context, 14.5, FontWeight.w600)),
            ),
            Icon(
              state == OptState.normal
                  ? Icons.radio_button_unchecked
                  : Icons.radio_button_checked,
              size: 21,
              color: state == OptState.normal
                  ? p.sub.withValues(alpha: 0.6)
                  : chipFg,
            ),
          ],
        ),
      ),
    );
  }
}

class FeedbackBanner extends StatelessWidget {
  final bool ok;
  final String text;
  const FeedbackBanner({super.key, required this.ok, required this.text});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ok
            ? (p.dark ? const Color(0xFF12352A) : const Color(0xFFE6F7EE))
            : (p.dark ? const Color(0xFF3A2226) : const Color(0xFFFDECEA)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok ? Icons.check_circle : Icons.warning_amber_rounded,
            size: 19,
            color: ok ? const Color(0xFF137333) : const Color(0xFFB3261E),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: ok
                    ? (p.dark
                          ? const Color(0xFF8FD6B4)
                          : const Color(0xFF137333))
                    : (p.dark
                          ? const Color(0xFFF3B8B3)
                          : const Color(0xFFB3261E)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Beranda (Track Picker) + Jelajah + Progres + Profil ----------
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  Future<void> _openTrack(
    Track t, {
    int? lesson,
    int? bug,
    int shellTab = 0,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TrackShell(
          track: t,
          initialTab: shellTab,
          initialLesson: lesson,
          initialBug: bug,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      BerandaTab(
        onOpenTrack: (t) => _openTrack(t),
        onOpenLesson: (t, i) => _openTrack(t, lesson: i),
        onOpenBug: (t, i) => _openTrack(t, bug: i, shellTab: 2),
        onLihatSemua: () => setState(() => tab = 1),
      ),
      JelajahTab(
        onOpenLesson: (t, i) => _openTrack(t, lesson: i),
        onOpenBug: (t, i) => _openTrack(t, bug: i, shellTab: 2),
      ),
      ProgresTab(onOpenTrack: (t) => _openTrack(t)),
      const ProfilTab(),
    ];
    return Scaffold(
      body: SafeArea(bottom: false, child: pages[tab]),
      bottomNavigationBar: BottomNav(
        index: tab,
        onTap: (i) => setState(() => tab = i),
        items: [
          (Icons.home_rounded, tr('Beranda', 'Home')),
          (Icons.explore_outlined, tr('Jelajah', 'Explore')),
          (Icons.bar_chart_rounded, tr('Progres', 'Progress')),
          (Icons.person_outline, tr('Profil', 'Profile')),
        ],
      ),
    );
  }
}

class TrackCard extends StatelessWidget {
  final Track track;
  final VoidCallback onTap;
  const TrackCard({super.key, required this.track, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final t = track;
    final frac = trackFraction(t);
    final (done, total) = trackCounts(t);
    final color = trackColor(t);
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrackIcon(track: t, size: 60),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        displayName(t),
                        style: ts(context, 17, FontWeight.w800),
                      ),
                    ),
                    Icon(Icons.description_outlined, size: 15, color: p.sub),
                    const SizedBox(width: 4),
                    Text(
                      tr('${materiCount(t)} Materi', '${materiCount(t)} Items'),
                      style: ts(context, 12.5, FontWeight.w600, p.sub),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        displayTagline(t),
                        style: ts(context, 13, FontWeight.w500, p.sub),
                      ),
                    ),
                    if (frac > 0 && frac < 1)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: ctaGradient,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          tr('Lanjutkan', 'Continue'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                ThinProgress(fraction: frac, color: color),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      tr(
                        'Progres ${(frac * 100).round()}%',
                        'Progress ${(frac * 100).round()}%',
                      ),
                      style: ts(context, 12.5, FontWeight.w600, p.sub),
                    ),
                    const Spacer(),
                    Text(
                      tr('$done dari $total selesai', '$done of $total done'),
                      style: ts(context, 12.5, FontWeight.w600, p.sub),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(top: 22),
            child: Icon(Icons.chevron_right, color: p.sub),
          ),
        ],
      ),
    );
  }
}

class SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hint;
  const SearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.hint,
  });
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: ts(context, 15, FontWeight.w500),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: ts(context, 15, FontWeight.w500, p.sub),
          prefixIcon: Icon(Icons.search, color: p.sub),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}

class BerandaTab extends StatefulWidget {
  final ValueChanged<Track> onOpenTrack;
  final void Function(Track, int) onOpenLesson;
  final void Function(Track, int) onOpenBug;
  final VoidCallback onLihatSemua;
  const BerandaTab({
    super.key,
    required this.onOpenTrack,
    required this.onOpenLesson,
    required this.onOpenBug,
    required this.onLihatSemua,
  });
  @override
  State<BerandaTab> createState() => _BerandaTabState();
}

class _BerandaTabState extends State<BerandaTab> {
  final _search = TextEditingController();
  String query = '';
  String filter = 'semua'; // semua | berjalan | belum | selesai

  bool _passFilter(Track t) {
    final f = trackFraction(t);
    return switch (filter) {
      'berjalan' => f > 0 && f < 1,
      'belum' => f == 0,
      'selesai' => f >= 1,
      _ => true,
    };
  }

  void _showFilter() {
    final p = Pal.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Filter track', 'Filter tracks'),
                style: ts(ctx, 17, FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (final (value, label) in [
                ('semua', tr('Semua track', 'All tracks')),
                ('berjalan', tr('Sedang berjalan', 'In progress')),
                ('belum', tr('Belum mulai', 'Not started')),
                ('selesai', tr('Sudah selesai', 'Completed')),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(label, style: ts(ctx, 15, FontWeight.w600)),
                  trailing: filter == value
                      ? const Icon(Icons.check_circle, color: teal)
                      : Icon(Icons.radio_button_unchecked, color: p.sub),
                  onTap: () {
                    setState(() => filter = value);
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBell() {
    final p = Pal.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.local_fire_department,
                    color: Color(0xFFFF7A1A),
                    size: 26,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    tr(
                      'Streak belajar: ${Progress.streak} hari',
                      'Learning streak: ${Progress.streak} days',
                    ),
                    style: ts(ctx, 17, FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                tr(
                  'Buka dan belajar tiap hari untuk menjaga streak. Satu micro-lesson 3–5 menit sudah cukup — belajar di HP, praktik di laptop.',
                  'Open and learn every day to keep your streak. One 3–5 minute micro-lesson is enough — learn on your phone, practice on a laptop.',
                ),
                style: ts(ctx, 14.5, FontWeight.w500, p.sub),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final q = query.trim().toLowerCase();
    final shownTracks = tracks
        .where(_passFilter)
        .where(
          (t) =>
              q.isEmpty ||
              displayName(t).toLowerCase().contains(q) ||
              t.tagline.toLowerCase().contains(q),
        )
        .toList();
    final lessonHits = <(Track, int)>[];
    final bugHits = <(Track, int)>[];
    if (q.isNotEmpty) {
      for (final t in tracks) {
        for (var i = 0; i < t.lessons.length; i++) {
          if (t.lessons[i].title.toLowerCase().contains(q)) {
            lessonHits.add((t, i));
          }
        }
        for (var i = 0; i < t.bugs.length; i++) {
          if (t.bugs[i].title.toLowerCase().contains(q)) bugHits.add((t, i));
        }
      }
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset('assets/icon.png', width: 44, height: 44),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: ts(context, 21, FontWeight.w800),
                  children: [
                    const TextSpan(text: 'CodeCraft '),
                    TextSpan(
                      text: 'Pocket',
                      style: TextStyle(
                        color: Pal.of(context).dark ? teal2 : teal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            CircleIconButton(
              icon: Icons.notifications_none_rounded,
              dot: true,
              onTap: _showBell,
            ),
          ],
        ),
        const SizedBox(height: 26),
        Text(
          tr('Halo, ${Profile.name}! 👋', 'Hello, ${Profile.name}! 👋'),
          style: ts(context, 27, FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          tr('Mau belajar apa hari ini?', 'What do you want to learn today?'),
          style: ts(context, 15.5, FontWeight.w500, p.sub),
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: p.chipBg,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.laptop_mac, size: 17, color: teal),
                const SizedBox(width: 8),
                Text(
                  tr(
                    'Belajar di HP, praktik di laptop',
                    'Learn on phone, practice on laptop',
                  ),
                  style: const TextStyle(
                    color: teal,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: SearchField(
                controller: _search,
                hint: tr(
                  'Cari bahasa atau materi…',
                  'Search language or topic…',
                ),
                onChanged: (v) => setState(() => query = v),
              ),
            ),
            const SizedBox(width: 10),
            InkWell(
              onTap: _showFilter,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.chipBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.tune, color: teal),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Text(
              tr('Pilih Track Belajar', 'Choose a Learning Track'),
              style: ts(context, 18, FontWeight.w800),
            ),
            const Spacer(),
            InkWell(
              onTap: widget.onLihatSemua,
              child: Row(
                children: [
                  Text(
                    tr('Lihat Semua', 'See All'),
                    style: const TextStyle(
                      color: teal,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 18, color: teal),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (shownTracks.isEmpty && lessonHits.isEmpty && bugHits.isEmpty)
          SoftCard(
            child: Text(
              tr(
                'Tidak ada yang cocok. Coba kata kunci atau filter lain.',
                'Nothing matches. Try another keyword or filter.',
              ),
              style: ts(context, 14.5, FontWeight.w500, p.sub),
            ),
          ),
        for (final t in shownTracks) ...[
          TrackCard(track: t, onTap: () => widget.onOpenTrack(t)),
          const SizedBox(height: 14),
        ],
        if (lessonHits.isNotEmpty || bugHits.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            tr('Hasil materi', 'Topic results'),
            style: ts(context, 16, FontWeight.w800),
          ),
          const SizedBox(height: 10),
          for (final (t, i) in lessonHits) ...[
            SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => widget.onOpenLesson(t, i),
              child: Row(
                children: [
                  TrackIcon(track: t, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.lessons[i].title,
                          style: ts(context, 15, FontWeight.w700),
                        ),
                        Text(
                          '${shortName(t)} · ${tr('Pelajaran', 'Lesson')} ${i + 1}',
                          style: ts(context, 12.5, FontWeight.w500, p.sub),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: p.sub),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          for (final (t, i) in bugHits) ...[
            SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => widget.onOpenBug(t, i),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFDECEA),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.bug_report,
                      color: Color(0xFFB3261E),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.bugs[i].title,
                          style: ts(context, 15, FontWeight.w700),
                        ),
                        Text(
                          '${shortName(t)} · Bug Lab',
                          style: ts(context, 12.5, FontWeight.w500, p.sub),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: p.sub),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
        const SizedBox(height: 8),
        Text(
          tr(
            'Belajar Dimanapun · v0.4.0 — offline-first, tanpa login. Progres tersimpan di HP ini per bahasa.',
            'Learn Anywhere · v0.4.0 — offline-first, no login. Progress is saved on this phone per language.',
          ),
          textAlign: TextAlign.center,
          style: ts(context, 12, FontWeight.w500, p.sub),
        ),
      ],
    );
  }
}

class JelajahTab extends StatefulWidget {
  final void Function(Track, int) onOpenLesson;
  final void Function(Track, int) onOpenBug;
  const JelajahTab({
    super.key,
    required this.onOpenLesson,
    required this.onOpenBug,
  });
  @override
  State<JelajahTab> createState() => _JelajahTabState();
}

class _JelajahTabState extends State<JelajahTab> {
  final _search = TextEditingController();
  String query = '';
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final q = query.trim().toLowerCase();
    bool match(String s) => q.isEmpty || s.toLowerCase().contains(q);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Text(
          tr('Jelajah Materi', 'Explore Topics'),
          style: ts(context, 24, FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          tr(
            'Semua pelajaran dan Bug Lab dari 5 track. Ketuk untuk membuka di track-nya.',
            'All lessons and Bug Lab cases from 5 tracks. Tap to open inside its track.',
          ),
          style: ts(context, 14.5, FontWeight.w500, p.sub),
        ),
        const SizedBox(height: 16),
        SearchField(
          controller: _search,
          hint: tr('Cari materi…', 'Search topics…'),
          onChanged: (v) => setState(() => query = v),
        ),
        for (final t in tracks) ...[
          if (t.lessons.any((l) => match(l.title)) ||
              t.bugs.any((b) => match(b.title))) ...[
            const SizedBox(height: 22),
            Row(
              children: [
                TrackIcon(track: t, size: 34),
                const SizedBox(width: 10),
                Text(displayName(t), style: ts(context, 17, FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < t.lessons.length; i++)
              if (match(t.lessons[i].title)) ...[
                SoftCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  onTap: () => widget.onOpenLesson(t, i),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.chipBg,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            color: teal,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          t.lessons[i].title,
                          style: ts(context, 15, FontWeight.w700),
                        ),
                      ),
                      Text(
                        '${t.lessons[i].minutes} ${tr('mnt', 'min')}',
                        style: ts(context, 12.5, FontWeight.w600, p.sub),
                      ),
                      Icon(Icons.chevron_right, color: p.sub),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            for (var i = 0; i < t.bugs.length; i++)
              if (match(t.bugs[i].title)) ...[
                SoftCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  onTap: () => widget.onOpenBug(t, i),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFDECEA),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.bug_report,
                          color: Color(0xFFB3261E),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          t.bugs[i].title,
                          style: ts(context, 15, FontWeight.w700),
                        ),
                      ),
                      Text(
                        'Bug Lab',
                        style: ts(context, 12.5, FontWeight.w600, p.sub),
                      ),
                      Icon(Icons.chevron_right, color: p.sub),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ],
      ],
    );
  }
}

class ProgresTab extends StatelessWidget {
  final ValueChanged<Track> onOpenTrack;
  const ProgresTab({super.key, required this.onOpenTrack});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Text(
          tr('Progres Belajar', 'Learning Progress'),
          style: ts(context, 24, FontWeight.w800),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0B2B3A), Color(0xFF00718F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.local_fire_department,
                color: Color(0xFFFF9E64),
                size: 40,
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Streak ${Progress.streak} hari',
                      '${Progress.streak}-day streak',
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    tr(
                      'Konsisten tiap hari, sekecil apa pun.',
                      'Stay consistent every day, however small.',
                    ),
                    style: const TextStyle(
                      color: Color(0xFFBFE3EE),
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (final t in tracks) ...[
          SoftCard(
            onTap: () => onOpenTrack(t),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ProgressRing(
                  fraction: trackFraction(t),
                  size: 62,
                  color: trackColor(t),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName(t),
                        style: ts(context, 16.5, FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          'Pelajaran ${Progress.set('done_${t.id}').length}/${t.lessons.length} · Ujian ${Progress.set('quiz_${t.id}').length}/${t.lessons.length} · Bug ${Progress.set('bugs_${t.id}').length}/${t.bugs.length} · Hafal ${Progress.set('cards_${t.id}').length}/${t.cards.length}',
                          'Lessons ${Progress.set('done_${t.id}').length}/${t.lessons.length} · Quiz ${Progress.set('quiz_${t.id}').length}/${t.lessons.length} · Bugs ${Progress.set('bugs_${t.id}').length}/${t.bugs.length} · Cards ${Progress.set('cards_${t.id}').length}/${t.cards.length}',
                        ),
                        style: ts(context, 12.5, FontWeight.w500, p.sub),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: p.sub),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class ProfilTab extends StatefulWidget {
  const ProfilTab({super.key});
  @override
  State<ProfilTab> createState() => _ProfilTabState();
}

class _ProfilTabState extends State<ProfilTab> {
  Future<void> _set(String key, String value) async {
    await Progress.prefs.setString(key, value);
    settingsTick.value++;
    if (mounted) setState(() {});
  }

  Future<void> _copyUid() async {
    await Clipboard.setData(ClipboardData(text: Profile.uid));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(tr('UID disalin', 'UID copied'))));
  }

  Future<void> _openEdit() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditProfilePage()),
    );
    if (mounted) setState(() {});
  }

  Widget _switchRow({
    required IconData icon,
    required String label,
    required String caption,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    final p = Pal.of(context);
    final enabled = onChanged != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.chipBg,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: teal, size: 23),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: ts(context, 15.5, FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    caption,
                    style: ts(context, 12.5, FontWeight.w500, p.sub),
                  ),
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: Colors.white,
              activeTrackColor: teal,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Text(tr('Profil', 'Profile'), style: ts(context, 24, FontWeight.w800)),
        const SizedBox(height: 16),
        SoftCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ProfileAvatar(size: 60),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Profile.name,
                          style: ts(context, 19, FontWeight.w800),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          Profile.title,
                          style: ts(context, 13.5, FontWeight.w500, p.sub),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.local_fire_department,
                              size: 16,
                              color: Color(0xFFFF7A1A),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              tr(
                                'Streak ${Progress.streak} hari',
                                '${Progress.streak}-day streak',
                              ),
                              style: ts(context, 13, FontWeight.w700),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Edit Profil', 'Edit Profile'),
                    onPressed: _openEdit,
                    style: IconButton.styleFrom(
                      backgroundColor: p.chipBg,
                      foregroundColor: teal,
                    ),
                    icon: const Icon(Icons.edit_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: _copyUid,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: p.chipBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.badge_outlined, size: 18, color: teal),
                      const SizedBox(width: 8),
                      Text(
                        'UID ${Profile.uid}',
                        style: ts(context, 13.5, FontWeight.w800),
                      ),
                      const Spacer(),
                      Icon(Icons.copy_rounded, size: 17, color: p.sub),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _openEdit,
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: Text(tr('Edit Profil', 'Edit Profile')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: teal,
                    side: const BorderSide(color: teal),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          tr('Pengaturan', 'Settings'),
          style: ts(context, 16.5, FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Builder(
          builder: (context) {
            final theme = Progress.prefs.getString('theme') ?? 'system';
            final lang = Progress.prefs.getString('lang') ?? 'id';
            final followSystem = theme == 'system';
            final darkOn = theme == 'dark';
            return Column(
              children: [
                _switchRow(
                  icon: Icons.phone_android_rounded,
                  label: tr('Ikuti sistem', 'Follow system'),
                  caption: followSystem
                      ? tr(
                          'Tema mengikuti pengaturan HP',
                          'Theme follows your phone',
                        )
                      : tr(
                          'Tema diatur manual di bawah',
                          'Theme is set manually below',
                        ),
                  value: followSystem,
                  onChanged: (v) =>
                      _set('theme', v ? 'system' : (darkOn ? 'dark' : 'light')),
                ),
                const SizedBox(height: 10),
                _switchRow(
                  icon: Icons.dark_mode_rounded,
                  label: tr('Mode gelap', 'Dark mode'),
                  caption: followSystem
                      ? tr(
                          'Nonaktif saat Ikuti sistem menyala',
                          'Disabled while Follow system is on',
                        )
                      : darkOn
                      ? tr('Dark aktif', 'Dark is on')
                      : tr('Light aktif', 'Light is on'),
                  value: darkOn,
                  onChanged: followSystem
                      ? null
                      : (v) => _set('theme', v ? 'dark' : 'light'),
                ),
                const SizedBox(height: 10),
                _switchRow(
                  icon: Icons.language_rounded,
                  label: tr('Bahasa English', 'English language'),
                  caption: lang == 'en'
                      ? 'English active'
                      : tr('Bahasa Indonesia aktif', 'Indonesian active'),
                  value: lang == 'en',
                  onChanged: (v) => _set('lang', v ? 'en' : 'id'),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        SoftCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline_rounded, color: teal, size: 21),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr(
                    'Bahasa mengubah tampilan aplikasi. Materi pelajaran saat ini Bahasa Indonesia.',
                    'Language changes the app interface. Lesson material is currently in Indonesian.',
                  ),
                  style: ts(context, 13.5, FontWeight.w500, p.sub),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'CodeCraft Pocket v0.4.0',
          textAlign: TextAlign.center,
          style: ts(context, 12.5, FontWeight.w600, p.sub),
        ),
      ],
    );
  }
}

/// Avatar lingkaran: inisial nama di atas warna pilihan profil.
/// Warna kuning memakai teks navy agar tetap terbaca.
class ProfileAvatar extends StatelessWidget {
  final double size;
  final String? initial;
  final Color? color;
  const ProfileAvatar({super.key, this.size = 60, this.initial, this.color});
  @override
  Widget build(BuildContext context) {
    final c = color ?? Profile.color;
    final onYellow = c == const Color(0xFFF9C51C);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [c, Color.lerp(c, teal2, 0.35)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
      ),
      child: Text(
        initial ?? Profile.initial,
        style: TextStyle(
          color: onYellow ? navy : Colors.white,
          fontSize: size * 0.43,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _name;
  late final TextEditingController _title;
  late int _colorIndex;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: Profile.name);
    _title = TextEditingController(
      text: Progress.prefs.getString('profile_title')?.trim().isNotEmpty == true
          ? Profile.title
          : tr('Calon Developer', 'Future Developer'),
    );
    _colorIndex = Profile.colorIndex;
  }

  @override
  void dispose() {
    _name.dispose();
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(
        () => _nameError = tr(
          'Nama tidak boleh kosong',
          'Name must not be empty',
        ),
      );
      return;
    }
    await Profile.save(
      name: name,
      title: _title.text.trim(),
      colorIndex: _colorIndex,
    );
    if (mounted) Navigator.pop(context, true);
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required int maxLength,
    String? error,
    ValueChanged<String>? onChanged,
  }) {
    final p = Pal.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: ts(context, 13.5, FontWeight.w700, p.sub)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLength: maxLength,
          onChanged: onChanged,
          style: ts(context, 15.5, FontWeight.w600),
          decoration: InputDecoration(
            filled: true,
            fillColor: p.chipBg,
            errorText: error,
            counterStyle: ts(context, 11, FontWeight.w500, p.sub),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: teal, width: 1.6),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final previewName = _name.text.trim().isEmpty
        ? Profile.name
        : _name.text.trim();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Edit Profil', 'Edit Profile'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Center(
              child: ProfileAvatar(
                size: 84,
                initial: previewName[0].toUpperCase(),
                color: Profile.colors[_colorIndex],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              previewName,
              textAlign: TextAlign.center,
              style: ts(context, 20, FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'UID ${Profile.uid}',
              textAlign: TextAlign.center,
              style: ts(context, 13, FontWeight.w700, p.sub),
            ),
            const SizedBox(height: 22),
            SoftCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _field(
                    label: tr('Nama', 'Name'),
                    controller: _name,
                    maxLength: 30,
                    error: _nameError,
                    onChanged: (_) => setState(() => _nameError = null),
                  ),
                  const SizedBox(height: 8),
                  _field(
                    label: tr('Status', 'Title'),
                    controller: _title,
                    maxLength: 40,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('Warna avatar', 'Avatar color'),
                    style: ts(context, 13.5, FontWeight.w700, p.sub),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (var i = 0; i < Profile.colors.length; i++)
                        InkWell(
                          onTap: () => setState(() => _colorIndex = i),
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 46,
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Profile.colors[i],
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _colorIndex == i
                                    ? teal
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                            child: _colorIndex == i
                                ? Icon(
                                    Icons.check_rounded,
                                    color:
                                        Profile.colors[i] ==
                                            const Color(0xFFF9C51C)
                                        ? navy
                                        : Colors.white,
                                    size: 22,
                                  )
                                : null,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SoftCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, color: teal, size: 21),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr(
                        'UID ini identitas lokal di perangkat ini, bukan akun server. UID tidak berubah saat profil diedit; hapus data atau install ulang total akan membuat UID baru.',
                        'This UID is a local identity on this device, not a server account. It does not change when you edit your profile; clearing data or fully reinstalling creates a new UID.',
                      ),
                      style: ts(context, 13.5, FontWeight.w500, p.sub),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            GradientButton(
              label: tr('Simpan Profil', 'Save Profile'),
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Dalam track: Belajar / Ujian / Bug Lab / Hafalan / Praktik ----------
class TrackShell extends StatefulWidget {
  final Track track;
  final int initialTab;
  final int? initialLesson;
  final int? initialBug;
  final int? initialExample;
  const TrackShell({
    super.key,
    required this.track,
    this.initialTab = 0,
    this.initialLesson,
    this.initialBug,
    this.initialExample,
  });
  @override
  State<TrackShell> createState() => _TrackShellState();
}

class _TrackShellState extends State<TrackShell> {
  late int tab;
  int? lessonIdx;
  int? bugIdx;
  CodeExample? openExample;
  @override
  void initState() {
    super.initState();
    tab = widget.initialTab;
    lessonIdx = widget.initialLesson;
    bugIdx = widget.initialBug;
    final examples = examplesFor(widget.track);
    if (widget.initialExample != null &&
        widget.initialExample! >= 0 &&
        widget.initialExample! < examples.length) {
      openExample = examples[widget.initialExample!];
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.track;
    final Widget page = switch (tab) {
      0 =>
        openExample != null
            ? HelloExamplePage(
                track: t,
                example: openExample!,
                onBack: () => setState(() => openExample = null),
              )
            : lessonIdx != null
            ? LessonDetail(
                key: ValueKey('lesson-$lessonIdx'),
                track: t,
                index: lessonIdx!,
                onBack: () => setState(() => lessonIdx = null),
                onNext: (i) => setState(() => lessonIdx = i),
                onDone: () => setState(() => lessonIdx = null),
              )
            : LearnList(
                track: t,
                onOpen: (i) => setState(() => lessonIdx = i),
                onOpenExample: (ex) => setState(() => openExample = ex),
              ),
      1 => QuizList(
        track: t,
        onOpen: (i) => setState(() {
          tab = 0;
          lessonIdx = i;
        }),
      ),
      2 =>
        bugIdx != null
            ? BugDetail(
                key: ValueKey('bug-$bugIdx'),
                track: t,
                index: bugIdx!,
                onBack: () => setState(() => bugIdx = null),
                onNext: (i) => setState(() => bugIdx = i),
              )
            : BugList(track: t, onOpen: (i) => setState(() => bugIdx = i)),
      3 => CardsTab(track: t),
      _ => PracticeTab(track: t),
    };
    return Scaffold(
      body: SafeArea(bottom: false, child: page),
      bottomNavigationBar: BottomNav(
        index: tab,
        onTap: (i) => setState(() {
          tab = i;
          if (i == 0) openExample = null;
        }),
        items: [
          (Icons.menu_book_rounded, tr('Belajar', 'Learn')),
          (Icons.assignment_outlined, tr('Ujian', 'Exam')),
          (Icons.bug_report, 'Bug Lab'),
          (Icons.style_outlined, tr('Hafalan', 'Cards')),
          (Icons.code_rounded, tr('Praktik', 'Practice')),
        ],
      ),
    );
  }
}

class TrackHeader extends StatelessWidget {
  final Track track;
  final VoidCallback onBack;
  final Widget? trailing;
  const TrackHeader({
    super.key,
    required this.track,
    required this.onBack,
    this.trailing,
  });
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Row(
      children: [
        CircleIconButton(icon: Icons.arrow_back_ios_new, onTap: onBack),
        const SizedBox(width: 12),
        TrackIcon(track: track, size: 42),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(shortName(track), style: ts(context, 18, FontWeight.w800)),
              Text(
                'Track • ${displayName(track)}',
                style: ts(context, 12.5, FontWeight.w500, p.sub),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

// ---------- Contoh proyek per track (data-driven) ----------
// Tangga contoh coding: mulai Hello World (Pemula), nanti tinggal tambah
// contoh level berikutnya (kalkulator, tebak angka, CRUD, dst) di daftar
// ini tanpa mengubah UI. Pemisahan per bahasa tetap: contoh track lain
// tidak pernah muncul di track ini.
class CodeExample {
  final String id;
  final int step;
  final String title;
  final String titleEn;
  final String level;
  final String levelEn;
  final String summary;
  final String summaryEn;
  final String file;
  final String code;
  final String goal;
  final List<String> explain;
  final List<String> steps;
  final String runCommand;
  final String expected;
  final String challenge;
  const CodeExample({
    required this.id,
    this.step = 1,
    required this.title,
    this.titleEn = 'First Project: Hello World',
    required this.level,
    this.levelEn = 'Beginner',
    this.summary = '',
    this.summaryEn = '',
    required this.file,
    required this.code,
    required this.goal,
    required this.explain,
    required this.steps,
    required this.runCommand,
    required this.expected,
    required this.challenge,
  });

  String get badge => step == 1 ? 'MULAI DARI SINI' : 'TANGGA $step';
  String get badgeEn => step == 1 ? 'START HERE' : 'STEP $step';
}

const codeExamples = <String, List<CodeExample>>{
  'python': [
    CodeExample(
      id: 'hello',
      title: 'Proyek Pertama: Hello World',
      level: 'Pemula',
      file: 'hello.py',
      code: 'print("Hello, World!")',
      goal: 'Program pertamamu di Python: menampilkan tulisan ke layar. Satu baris ini fondasi semua program berikutnya.',
      explain: [
        'print(...) adalah perintah Python untuk menampilkan sesuatu ke layar.',
        '"Hello, World!" adalah teks (string) — selalu diapit tanda kutip.',
        'Tidak ada titik koma di akhir baris; Python cukup satu perintah per baris.',
      ],
      steps: [
        'Di laptop, buat file baru bernama hello.py.',
        'Isi file dengan kode di atas, lalu simpan.',
        'Buka terminal di folder file itu dan jalankan perintah run di bawah.',
      ],
      runCommand: 'python hello.py',
      expected: 'Hello, World!',
      challenge: 'Ubah teksnya jadi namamu, misalnya print("Hello, Danryu!"), simpan, lalu jalankan lagi.',
    ),
    CodeExample(
      id: 'struk-belanja',
      step: 2,
      title: 'Tangga 2: Struk Belanja',
      titleEn: 'Step 2: Shopping Receipt',
      level: 'Pemula+',
      levelEn: 'Beginner+',
      summary: 'Variabel + f-string: hitung total belanja, diskon 10%, dan kembalian seperti struk kasir.',
      summaryEn: 'Variables + f-strings: calculate a shopping total, a 10% discount, and the change like a cashier receipt.',
      file: 'struk.py',
      code: 'harga_kopi = 15000\njumlah_kopi = 2\nharga_roti = 12000\n\ntotal = harga_kopi * jumlah_kopi + harga_roti\ndiskon = total * 10 // 100\nbayar = total - diskon\nuang = 50000\nkembalian = uang - bayar\n\nprint("=== Struk Belanja ===")\nprint(f"Kopi x{jumlah_kopi}: Rp{harga_kopi * jumlah_kopi}")\nprint(f"Roti: Rp{harga_roti}")\nprint(f"Total: Rp{total}")\nprint(f"Diskon 10%: -Rp{diskon}")\nprint(f"Bayar: Rp{bayar}")\nprint(f"Uang: Rp{uang}")\nprint(f"Kembalian: Rp{kembalian}")',
      goal: 'Membuat struk belanja sederhana: variabel menyimpan harga, Python menghitung total, diskon 10%, dan kembalian, lalu f-string mencetaknya rapi.',
      explain: [
        'harga_kopi, jumlah_kopi, dan harga_roti adalah variabel berisi angka (int).',
        'total = 15000 * 2 + 12000, hasilnya 42000. Perkalian dikerjakan sebelum penjumlahan.',
        'diskon = total * 10 // 100 menghasilkan 4200. Tanda // adalah pembagian bulat, jadi hasilnya tetap int.',
        'bayar = 42000 - 4200 = 37800, lalu kembalian = 50000 - 37800 = 12200.',
        'f"Total: Rp{total}" adalah f-string: nilai variabel di dalam { } disisipkan ke teks.',
        'Setiap print(...) mencetak satu baris struk.',
      ],
      steps: [
        'Di laptop, buat file baru bernama struk.py.',
        'Isi file dengan kode di atas, lalu simpan.',
        'Buka terminal di folder file itu dan jalankan perintah run di bawah.',
        'Bandingkan angka strukmu dengan hasil yang diharapkan.',
      ],
      runCommand: 'python struk.py',
      expected: '=== Struk Belanja ===\nKopi x2: Rp30000\nRoti: Rp12000\nTotal: Rp42000\nDiskon 10%: -Rp4200\nBayar: Rp37800\nUang: Rp50000\nKembalian: Rp12200',
      challenge: 'Tambahkan barang ketiga, misalnya harga_teh = 8000, masukkan ke total, lalu tebak dulu total, diskon, dan kembaliannya sebelum menjalankan.',
    ),
    CodeExample(
      id: 'tebak-angka',
      step: 3,
      title: 'Tangga 3: Tebak Angka',
      titleEn: 'Step 3: Guess the Number',
      level: 'Menengah',
      levelEn: 'Intermediate',
      summary: 'input() + if/else + while: komputer memilih angka rahasia, kamu menebak sampai benar.',
      summaryEn: 'input() + if/else + while: the computer picks a secret number and you guess until you get it.',
      file: 'tebak.py',
      code: 'import random\n\nrahasia = random.randint(1, 100)\ntebakan = 0\n\nprint("Aku memilih angka 1-100. Tebak ya!")\n\nwhile True:\n    tebakan += 1\n    jawab = int(input("Tebakanmu: "))\n\n    if jawab < rahasia:\n        print("Terlalu kecil, coba lebih besar.")\n    elif jawab > rahasia:\n        print("Terlalu besar, coba lebih kecil.")\n    else:\n        print(f"Benar! Angkanya {rahasia}. Kamu menebak {tebakan} kali.")\n        break',
      goal: 'Membuat permainan tebak angka: komputer memilih angka rahasia 1–100, kamu menebak berulang kali dengan petunjuk terlalu besar atau terlalu kecil sampai benar.',
      explain: [
        'import random mengambil modul acak bawaan Python; random.randint(1, 100) memilih angka bulat acak dari 1 sampai 100.',
        'tebakan = 0 adalah penghitung jumlah tebakanmu.',
        'while True mengulang terus sampai dihentikan break — cocok karena kita belum tahu tebakan ke berapa yang benar.',
        'input("Tebakanmu: ") menunggu kamu mengetik; int(...) mengubah ketikan teks menjadi angka.',
        'if / elif / else membandingkan jawaban dengan rahasia dan memberi petunjuk arah.',
        'Saat jawaban sama, pesan benar dicetak dengan f-string lalu break menghentikan perulangan.',
      ],
      steps: [
        'Di laptop, buat file baru bernama tebak.py.',
        'Isi file dengan kode di atas, lalu simpan.',
        'Buka terminal di folder file itu dan jalankan perintah run di bawah.',
        'Ketik tebakanmu lalu Enter; ikuti petunjuk terlalu besar/kecil sampai benar.',
      ],
      runCommand: 'python tebak.py',
      expected: 'Contoh satu permainan (angka rahasiamu akan berbeda):\nAku memilih angka 1-100. Tebak ya!\nTebakanmu: 50\nTerlalu kecil, coba lebih besar.\nTebakanmu: 75\nTerlalu kecil, coba lebih besar.\nTebakanmu: 90\nTerlalu besar, coba lebih kecil.\nTebakanmu: 82\nBenar! Angkanya 82. Kamu menebak 4 kali.',
      challenge: 'Ubah rentangnya jadi 1–50 (randint(1, 50) dan teks pembukanya), lalu coba selesaikan dalam 6 tebakan atau kurang dengan strategi membagi dua.',
    ),
    CodeExample(
      id: "daftar-belanja",
      step: 4,
      title: "Tangga 4: Daftar Belanja",
      titleEn: "Step 4: Shopping List",
      level: "Menengah+",
      levelEn: "Intermediate+",
      summary: "List + for: tambah item, tampilkan bernomor, hapus item, dan hitung total harga lewat menu.",
      summaryEn: "List + for: add items, show them numbered, delete items, and total the price through a menu.",
      file: "daftar.py",
      code: "belanja = []\n\nwhile True:\n    print(\"\\n1. Tambah item\")\n    print(\"2. Tampilkan daftar\")\n    print(\"3. Hapus item\")\n    print(\"4. Selesai\")\n    pilihan = input(\"Pilih menu: \")\n\n    if pilihan == \"1\":\n        nama = input(\"Nama item: \")\n        harga = int(input(\"Harga: \"))\n        belanja.append((nama, harga))\n        print(f\"{nama} ditambahkan.\")\n    elif pilihan == \"2\":\n        if not belanja:\n            print(\"Daftar masih kosong.\")\n        total = 0\n        for nomor, (nama, harga) in enumerate(belanja, start=1):\n            print(f\"{nomor}. {nama} - Rp{harga}\")\n            total += harga\n        print(f\"Total: Rp{total}\")\n    elif pilihan == \"3\":\n        nomor = int(input(\"Nomor item yang dihapus: \"))\n        if 1 <= nomor <= len(belanja):\n            nama, harga = belanja.pop(nomor - 1)\n            print(f\"{nama} dihapus.\")\n        else:\n            print(\"Nomor tidak ada.\")\n    elif pilihan == \"4\":\n        print(\"Selesai. Selamat belanja!\")\n        break\n    else:\n        print(\"Pilihan tidak dikenal.\")",
      goal: "Membuat aplikasi daftar belanja dengan menu: kamu bisa menambah item beserta harga, menampilkan daftar bernomor dengan total, dan menghapus item berdasarkan nomornya.",
      explain: [
        "belanja = [] adalah list kosong tempat semua item disimpan; tiap item berupa tuple (nama, harga).",
        "while True menampilkan menu berulang; input(\"Pilih menu: \") membaca pilihanmu sebagai teks \"1\" sampai \"4\".",
        "Pilihan 1: belanja.append((nama, harga)) menambahkan item baru ke akhir list.",
        "Pilihan 2: enumerate(belanja, start=1) memberi nomor mulai 1 saat for berjalan, sambil total dijumlahkan.",
        "Pilihan 3: belanja.pop(nomor - 1) menghapus item — nomor tampilan mulai 1, indeks list mulai 0, jadi dikurangi 1.",
        "Pemeriksaan 1 <= nomor <= len(belanja) menjaga agar nomor di luar daftar tidak membuat program error.",
        "Pilihan 4 menjalankan break untuk keluar dari perulangan dan mengakhiri program.",
      ],
      steps: [
        "Di laptop, buat file baru bernama daftar.py.",
        "Isi file dengan kode di atas, lalu simpan.",
        "Jalankan perintah run di bawah, lalu coba urutan: 1 Kopi 15000, 1 Roti 12000, 2, 3 nomor 1, 2, 4.",
      ],
      runCommand: "python daftar.py",
      expected: "Sesudah menambah Kopi dan Roti lalu memilih menu 2:\n1. Kopi - Rp15000\n2. Roti - Rp12000\nTotal: Rp27000\nSesudah menghapus nomor 1 dan menampilkan lagi:\n1. Roti - Rp12000\nTotal: Rp12000",
      challenge: "Tambahkan menu 5 \"Kosongkan daftar\" yang mengosongkan belanja dengan belanja.clear(), lalu uji tambah item, kosongkan, dan tampilkan.",
    ),
    CodeExample(
      id: "kasir-warung",
      step: 5,
      title: "Tangga 5: Kasir Warung",
      titleEn: "Step 5: Food Stall Cashier",
      level: "Lanjutan",
      levelEn: "Advanced",
      summary: "Function + dict: menu dan harga tersimpan rapi, pesan beberapa item, struk dicetak oleh fungsi.",
      summaryEn: "Functions + dict: menu and prices stored neatly, order several items, and a function prints the receipt.",
      file: "kasir.py",
      code: "menu = {\n    \"nasi\": 12000,\n    \"ayam\": 15000,\n    \"es teh\": 5000,\n    \"kerupuk\": 3000,\n}\n\ndef cetak_struk(pesanan):\n    print(\"\\n=== Struk Warung ===\")\n    total = 0\n    for nama, jumlah in pesanan.items():\n        subtotal = menu[nama] * jumlah\n        total += subtotal\n        print(f\"{nama} x{jumlah}: Rp{subtotal}\")\n    print(f\"Total bayar: Rp{total}\")\n\npesanan = {}\nprint(\"Menu:\", \", \".join(menu))\nprint(\"Ketik nama menu, atau 'selesai' untuk berhenti.\")\n\nwhile True:\n    nama = input(\"Pesan apa? \").lower()\n    if nama == \"selesai\":\n        break\n    if nama not in menu:\n        print(\"Menu tidak ada.\")\n        continue\n    jumlah = int(input(\"Berapa? \"))\n    pesanan[nama] = pesanan.get(nama, 0) + jumlah\n\ncetak_struk(pesanan)",
      goal: "Membuat kasir warung: menu beserta harga disimpan di dict, kamu memesan item berkali-kali, lalu sebuah fungsi mencetak struknya.",
      explain: [
        "menu adalah dict: kunci nama makanan, nilai harganya. menu[\"ayam\"] menghasilkan 15000.",
        "def cetak_struk(pesanan) mendefinisikan fungsi; isinya baru jalan saat dipanggil di baris terakhir.",
        "Di dalam fungsi, for nama, jumlah in pesanan.items() berjalan melewati tiap pesanan; subtotal = harga × jumlah.",
        "\", \".join(menu) menggabungkan nama-nama menu jadi satu teks dipisah koma untuk ditampilkan.",
        ".lower() mengubah ketikanmu jadi huruf kecil semua, jadi \"Nasi\" dan \"nasi\" sama-sama dikenali.",
        "if nama not in menu menolak pesanan yang tidak ada di menu, lalu continue lanjut ke putaran berikutnya.",
        "pesanan.get(nama, 0) mengambil jumlah lama atau 0 bila belum pernah dipesan, jadi pesan item yang sama dua kali akan dijumlahkan.",
      ],
      steps: [
        "Di laptop, buat file baru bernama kasir.py.",
        "Isi file dengan kode di atas, lalu simpan.",
        "Jalankan perintah run di bawah, pesan nasi 2, es teh 1, coba pesan pizza, lalu ketik selesai.",
      ],
      runCommand: "python kasir.py",
      expected: "Menu: nasi, ayam, es teh, kerupuk\nSesudah memesan nasi x2 dan es teh x1 lalu selesai:\n=== Struk Warung ===\nnasi x2: Rp24000\nes teh x1: Rp5000\nTotal bayar: Rp29000\nMemesan pizza menampilkan \"Menu tidak ada.\"",
      challenge: "Tambahkan menu \"telur\": 4000 ke dict, lalu buat diskon 10% di dalam cetak_struk bila total di atas Rp50000.",
    ),
    CodeExample(
      id: "pengelola-nilai",
      step: 6,
      title: "Proyek Mini: Pengelola Nilai Kelas",
      titleEn: "Mini Project: Class Grade Manager",
      level: "Proyek Mini",
      levelEn: "Mini Project",
      summary: "Proyek mini Python: dari daftar nama+nilai hitung rata-rata, nilai tertinggi/terendah, dan siapa saja yang lulus.",
      summaryEn: "Python mini project: from a name+score list, compute the average, highest/lowest scores, and who passes.",
      file: "nilai.py",
      code: "siswa = [\n    (\"Andi\", 82),\n    (\"Budi\", 67),\n    (\"Citra\", 95),\n    (\"Dewi\", 74),\n    (\"Eko\", 58),\n]\n\ntotal = 0\ntertinggi = siswa[0]\nterendah = siswa[0]\nlulus = []\n\nfor nama, nilai in siswa:\n    total += nilai\n    if nilai > tertinggi[1]:\n        tertinggi = (nama, nilai)\n    if nilai < terendah[1]:\n        terendah = (nama, nilai)\n    if nilai >= 70:\n        lulus.append(nama)\n\nrata_rata = total / len(siswa)\n\nprint(f\"Jumlah siswa: {len(siswa)}\")\nprint(f\"Rata-rata: {rata_rata:.1f}\")\nprint(f\"Tertinggi: {tertinggi[0]} ({tertinggi[1]})\")\nprint(f\"Terendah: {terendah[0]} ({terendah[1]})\")\nprint(\"Lulus:\", \", \".join(lulus))",
      goal: "Proyek mini pertamamu yang utuh di Python: mengolah data lima siswa untuk menghasilkan laporan kelas — rata-rata, nilai tertinggi, nilai terendah, dan daftar yang lulus.",
      explain: [
        "siswa adalah list berisi tuple (nama, nilai); siswa[0] adalah (\"Andi\", 82).",
        "tertinggi dan terendah dimulai dari siswa pertama, lalu diganti bila menemukan nilai yang lebih ekstrem.",
        "for nama, nilai in siswa membongkar tiap tuple jadi dua variabel sekaligus.",
        "total += nilai menjumlahkan semua nilai: 82+67+95+74+58 = 376.",
        "if nilai >= 70: lulus.append(nama) mengumpulkan nama yang lulus ke list baru.",
        "rata_rata = total / len(siswa) menghasilkan 376 / 5 = 75.2; format :.1f mencetak satu angka di belakang koma.",
        "\", \".join(lulus) menggabungkan nama-nama lulus jadi satu baris teks.",
      ],
      steps: [
        "Di laptop, buat file baru bernama nilai.py.",
        "Isi file dengan kode di atas, lalu simpan.",
        "Jalankan perintah run di bawah dan cocokkan laporannya.",
        "Ganti nama dan nilai siswa dengan data kelasmu, jalankan lagi.",
      ],
      runCommand: "python nilai.py",
      expected: "Jumlah siswa: 5\nRata-rata: 75.2\nTertinggi: Citra (95)\nTerendah: Eko (58)\nLulus: Andi, Citra, Dewi",
      challenge: "Tambahkan dua siswa lagi dan cetak juga jumlah yang tidak lulus. Petunjuk: len(siswa) - len(lulus).",
    ),
  ],
  'flutter': [
    CodeExample(
      id: 'hello',
      title: 'Proyek Pertama: Hello World',
      level: 'Pemula',
      file: 'main.dart',
      code: "import 'package:flutter/material.dart';\n\nvoid main() {\n  runApp(const MyApp());\n}\n\nclass MyApp extends StatelessWidget {\n  const MyApp({super.key});\n  @override\n  Widget build(BuildContext context) {\n    return const MaterialApp(\n      home: Scaffold(\n        body: Center(\n          child: Text('Hello, World!'),\n        ),\n      ),\n    );\n  }\n}",
      goal: 'Aplikasi pertamamu di Flutter: satu layar dengan tulisan Hello, World! tepat di tengah.',
      explain: [
        "import 'package:flutter/material.dart' mengambil kotak peralatan UI Flutter.",
        'void main() adalah pintu masuk program; runApp menjalankan aplikasi MyApp.',
        'StatelessWidget adalah widget yang tampilannya tetap, tidak berubah sendiri.',
        'MaterialApp membungkus aplikasi, Scaffold adalah rangka layarnya.',
        'Center menaruh isinya di tengah, Text menampilkan tulisan Hello, World!.',
      ],
      steps: [
        'Di laptop, buat proyek: flutter create hello_world lalu masuk foldernya.',
        'Buka lib/main.dart, hapus isinya, ganti dengan kode di atas, simpan.',
        'Jalankan perintah run di bawah, lalu pilih HP/emulator tujuan.',
      ],
      runCommand: 'flutter run',
      expected:
          'Aplikasi terbuka dengan tulisan Hello, World! di tengah layar.',
      challenge: "Ubah teksnya jadi namamu, misalnya Text('Hello, Danryu!'), simpan, lalu tekan r di terminal untuk hot reload.",
    ),
    CodeExample(
      id: 'kartu-profil',
      step: 2,
      title: 'Tangga 2: Kartu Profil',
      titleEn: 'Step 2: Profile Card',
      level: 'Pemula+',
      levelEn: 'Beginner+',
      summary: 'StatelessWidget: susun avatar lingkaran, nama, status, dan tombol jadi satu kartu profil.',
      summaryEn: 'StatelessWidget: arrange a circular avatar, name, status, and button into one profile card.',
      file: 'main.dart',
      code: "import 'package:flutter/material.dart';\n\nvoid main() {\n  runApp(const MyApp());\n}\n\nclass MyApp extends StatelessWidget {\n  const MyApp({super.key});\n  @override\n  Widget build(BuildContext context) {\n    return const MaterialApp(\n      home: Scaffold(\n        body: Center(child: ProfileCard()),\n      ),\n    );\n  }\n}\n\nclass ProfileCard extends StatelessWidget {\n  const ProfileCard({super.key});\n  @override\n  Widget build(BuildContext context) {\n    return Card(\n      margin: const EdgeInsets.all(24),\n      child: Padding(\n        padding: const EdgeInsets.all(24),\n        child: Column(\n          mainAxisSize: MainAxisSize.min,\n          children: [\n            const CircleAvatar(\n              radius: 40,\n              backgroundColor: Colors.teal,\n              child: Text(\n                'D',\n                style: TextStyle(fontSize: 32, color: Colors.white),\n              ),\n            ),\n            const SizedBox(height: 16),\n            const Text(\n              'Danryu',\n              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),\n            ),\n            const SizedBox(height: 4),\n            const Text('Calon Developer'),\n            const SizedBox(height: 16),\n            ElevatedButton(\n              onPressed: () {\n                ScaffoldMessenger.of(context).showSnackBar(\n                  const SnackBar(content: Text('Halo dari kartu profil!')),\n                );\n              },\n              child: const Text('Sapa Saya'),\n            ),\n          ],\n        ),\n      ),\n    );\n  }\n}",
      goal: 'Membuat kartu profil pertamamu: widget StatelessWidget buatan sendiri berisi avatar lingkaran, nama, status, dan tombol. Tombolnya baru menampilkan pesan SnackBar — aksi yang mengubah tampilan menyusul di tangga berikutnya saat belajar StatefulWidget.',
      explain: [
        'ProfileCard adalah StatelessWidget buatan sendiri: satu widget utuh yang bisa dipakai ulang, tampilannya tetap.',
        'Card memberi kotak bertepi membulat dengan bayangan; Padding memberi jarak 24 di dalam kartu.',
        'Column menyusun isinya ke bawah; mainAxisSize.min membuat kartu setinggi isinya saja.',
        'CircleAvatar adalah lingkaran avatar; huruf D di dalamnya inisial nama.',
        'Text nama memakai TextStyle besar dan bold, Text status ukuran biasa di bawahnya.',
        'SizedBox adalah jarak kosong antar widget.',
        'ElevatedButton menjalankan onPressed saat ditekan; ScaffoldMessenger menampilkan SnackBar pesan kecil di bawah layar. Aksi asli yang mengubah data menyusul di tangga berikutnya.',
      ],
      steps: [
        'Di laptop, buat proyek: flutter create kartu_profil lalu masuk foldernya.',
        'Buka lib/main.dart, hapus isinya, ganti dengan kode di atas, simpan.',
        'Jalankan perintah run di bawah, lalu pilih HP/emulator tujuan.',
        'Tekan tombol Sapa Saya dan lihat pesan yang muncul di bawah layar.',
      ],
      runCommand: 'flutter run',
      expected: 'Kartu di tengah layar berisi avatar lingkaran D, nama Danryu, status Calon Developer, dan tombol Sapa Saya. Menekan tombol menampilkan pesan "Halo dari kartu profil!" di bawah layar.',
      challenge: 'Ganti nama, inisial, dan status jadi milikmu, lalu ubah warna avatar dari Colors.teal ke warna lain, misalnya Colors.orange. Simpan dan tekan r untuk hot reload.',
    ),
    CodeExample(
      id: 'penghitung-tap',
      step: 3,
      title: 'Tangga 3: Penghitung Tap',
      titleEn: 'Step 3: Tap Counter',
      level: 'Menengah',
      levelEn: 'Intermediate',
      summary: 'StatefulWidget + setState: angka naik/turun dengan tombol, bisa reset, berubah warna di angka 10.',
      summaryEn: 'StatefulWidget + setState: a number goes up/down with buttons, can reset, and changes color at 10.',
      file: 'main.dart',
      code: "import 'package:flutter/material.dart';\n\nvoid main() {\n  runApp(const MyApp());\n}\n\nclass MyApp extends StatelessWidget {\n  const MyApp({super.key});\n  @override\n  Widget build(BuildContext context) {\n    return const MaterialApp(\n      home: PenghitungTap(),\n    );\n  }\n}\n\nclass PenghitungTap extends StatefulWidget {\n  const PenghitungTap({super.key});\n  @override\n  State<PenghitungTap> createState() => _PenghitungTapState();\n}\n\nclass _PenghitungTapState extends State<PenghitungTap> {\n  int angka = 0;\n\n  @override\n  Widget build(BuildContext context) {\n    return Scaffold(\n      body: Center(\n        child: Column(\n          mainAxisSize: MainAxisSize.min,\n          children: [\n            Text(\n              '\$angka',\n              style: TextStyle(\n                fontSize: 72,\n                fontWeight: FontWeight.bold,\n                color: angka >= 10 ? Colors.orange : Colors.teal,\n              ),\n            ),\n            const SizedBox(height: 24),\n            Row(\n              mainAxisSize: MainAxisSize.min,\n              children: [\n                ElevatedButton(\n                  onPressed: () {\n                    setState(() {\n                      angka--;\n                    });\n                  },\n                  child: const Text('Kurang -1'),\n                ),\n                const SizedBox(width: 12),\n                ElevatedButton(\n                  onPressed: () {\n                    setState(() {\n                      angka++;\n                    });\n                  },\n                  child: const Text('Tambah +1'),\n                ),\n              ],\n            ),\n            const SizedBox(height: 12),\n            TextButton(\n              onPressed: () {\n                setState(() {\n                  angka = 0;\n                });\n              },\n              child: const Text('Reset'),\n            ),\n          ],\n        ),\n      ),\n    );\n  }\n}",
      goal: 'Membuat aplikasi yang tampilannya berubah saat dipakai: angka besar di tengah layar naik dan turun dengan tombol, bisa di-reset, dan berubah oranye saat mencapai 10.',
      explain: [
        'PenghitungTap adalah StatefulWidget: widget yang punya keadaan (state) yang bisa berubah, beda dengan StatelessWidget di tangga sebelumnya.',
        'createState membuat _PenghitungTapState, tempat variabel angka dan tampilan tinggal.',
        'int angka = 0 adalah state-nya; Text menampilkan nilainya lewat interpolasi \$angka.',
        'setState(() { angka++; }) mengubah angka SEKALIGUS memberi tahu Flutter untuk menggambar ulang layar — tanpa setState, angka berubah tapi tampilan tidak.',
        'color: angka >= 10 ? Colors.orange : Colors.teal memilih warna oranye mulai angka 10, teal di bawahnya.',
        'Tombol Kurang mengurangi, Tambah menambah, Reset mengembalikan angka ke 0 — semuanya lewat setState.',
      ],
      steps: [
        'Di laptop, buat proyek: flutter create penghitung_tap lalu masuk foldernya.',
        'Buka lib/main.dart, hapus isinya, ganti dengan kode di atas, simpan.',
        'Jalankan perintah run di bawah, lalu pilih HP/emulator tujuan.',
        'Tekan Tambah +1 sepuluh kali dan lihat angkanya berubah oranye; tekan Reset untuk kembali ke 0.',
      ],
      runCommand: 'flutter run',
      expected: 'Angka 0 besar berwarna teal di tengah layar, dengan tombol Kurang -1, Tambah +1, dan Reset. Menekan Tambah menaikkan angka; di angka 10 warnanya berubah oranye; Reset mengembalikannya ke 0 teal.',
      challenge: 'Tambahkan tombol "Tambah +10" dan buat angka berubah merah bila negatif. Petunjuk: warna memakai rangkaian kondisi angka >= 10 ? oranye : angka < 0 ? merah : teal.',
    ),
    CodeExample(
      id: "daftar-menu",
      step: 4,
      title: "Tangga 4: Daftar Menu",
      titleEn: "Step 4: Menu List",
      level: "Menengah+",
      levelEn: "Intermediate+",
      summary: "ListView.builder: daftar makanan dan harga, ketuk item untuk membuka halaman detailnya.",
      summaryEn: "ListView.builder: a list of food and prices; tap an item to open its detail page.",
      file: "main.dart",
      code: "import 'package:flutter/material.dart';\n\nvoid main() {\n  runApp(const MyApp());\n}\n\nclass Menu {\n  final String nama;\n  final int harga;\n  const Menu(this.nama, this.harga);\n}\n\nconst daftarMenu = [\n  Menu('Nasi Ayam', 18000),\n  Menu('Mie Goreng', 15000),\n  Menu('Es Teh', 5000),\n  Menu('Kopi Susu', 12000),\n];\n\nclass MyApp extends StatelessWidget {\n  const MyApp({super.key});\n  @override\n  Widget build(BuildContext context) {\n    return const MaterialApp(home: HalamanMenu());\n  }\n}\n\nclass HalamanMenu extends StatelessWidget {\n  const HalamanMenu({super.key});\n  @override\n  Widget build(BuildContext context) {\n    return Scaffold(\n      appBar: AppBar(title: const Text('Daftar Menu')),\n      body: ListView.builder(\n        itemCount: daftarMenu.length,\n        itemBuilder: (context, i) {\n          final menu = daftarMenu[i];\n          return ListTile(\n            leading: const Icon(Icons.restaurant_menu),\n            title: Text(menu.nama),\n            subtitle: Text('Rp\${menu.harga}'),\n            trailing: const Icon(Icons.chevron_right),\n            onTap: () {\n              Navigator.push(\n                context,\n                MaterialPageRoute(\n                  builder: (_) => HalamanDetail(menu: menu),\n                ),\n              );\n            },\n          );\n        },\n      ),\n    );\n  }\n}\n\nclass HalamanDetail extends StatelessWidget {\n  final Menu menu;\n  const HalamanDetail({super.key, required this.menu});\n  @override\n  Widget build(BuildContext context) {\n    return Scaffold(\n      appBar: AppBar(title: Text(menu.nama)),\n      body: Center(\n        child: Column(\n          mainAxisSize: MainAxisSize.min,\n          children: [\n            const Icon(Icons.restaurant, size: 64),\n            const SizedBox(height: 16),\n            Text(\n              menu.nama,\n              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),\n            ),\n            const SizedBox(height: 8),\n            Text('Harga: Rp\${menu.harga}'),\n          ],\n        ),\n      ),\n    );\n  }\n}",
      goal: "Membuat aplikasi dua halaman: daftar menu makanan yang bisa di-scroll, dan halaman detail yang terbuka saat item diketuk.",
      explain: [
        "class Menu adalah cetakan data: tiap menu punya nama dan harga; const Menu(this.nama, this.harga) konstruktornya.",
        "daftarMenu adalah list berisi empat Menu — data dan tampilan terpisah, jadi menambah menu cukup tambah satu baris data.",
        "ListView.builder membuat baris daftar sesuai itemCount; itemBuilder dipanggil untuk tiap indeks i.",
        "ListTile adalah baris siap pakai: leading ikon kiri, title judul, subtitle teks kecil, trailing ikon kanan.",
        "onTap pada ListTile menjalankan Navigator.push untuk membuka halaman baru di atas halaman sekarang.",
        "MaterialPageRoute(builder: (_) => HalamanDetail(menu: menu)) membawa data menu yang diketuk ke halaman detail.",
        "HalamanDetail menerima menu lewat konstruktor dan menampilkannya; tombol kembali otomatis muncul di AppBar.",
      ],
      steps: [
        "Di laptop, buat proyek: flutter create daftar_menu lalu masuk foldernya.",
        "Buka lib/main.dart, ganti isinya dengan kode di atas, simpan.",
        "Jalankan flutter run, ketuk salah satu menu, lalu kembali dengan tombol back.",
      ],
      runCommand: "flutter run",
      expected: "Halaman Daftar Menu berisi Nasi Ayam Rp18000, Mie Goreng Rp15000, Es Teh Rp5000, Kopi Susu Rp12000. Mengetuk Nasi Ayam membuka halaman detail berisi ikon, nama, dan Harga: Rp18000.",
      challenge: "Tambahkan dua menu lagi ke daftarMenu dan tampilkan nomor urut di leading, misalnya CircleAvatar(child: Text('\${i + 1}')).",
    ),
    CodeExample(
      id: "form-sederhana",
      step: 5,
      title: "Tangga 5: Form Sederhana",
      titleEn: "Step 5: Simple Form",
      level: "Lanjutan",
      levelEn: "Advanced",
      summary: "TextField + validasi: nama tidak boleh kosong, pesan sapaan muncul sesudah tombol Kirim ditekan.",
      summaryEn: "TextField + validation: the name must not be empty, and a greeting appears after tapping Send.",
      file: "main.dart",
      code: "import 'package:flutter/material.dart';\n\nvoid main() {\n  runApp(const MyApp());\n}\n\nclass MyApp extends StatelessWidget {\n  const MyApp({super.key});\n  @override\n  Widget build(BuildContext context) {\n    return const MaterialApp(home: FormSederhana());\n  }\n}\n\nclass FormSederhana extends StatefulWidget {\n  const FormSederhana({super.key});\n  @override\n  State<FormSederhana> createState() => _FormSederhanaState();\n}\n\nclass _FormSederhanaState extends State<FormSederhana> {\n  final _formKey = GlobalKey<FormState>();\n  final _namaController = TextEditingController();\n  String _pesan = '';\n\n  @override\n  void dispose() {\n    _namaController.dispose();\n    super.dispose();\n  }\n\n  @override\n  Widget build(BuildContext context) {\n    return Scaffold(\n      appBar: AppBar(title: const Text('Form Sederhana')),\n      body: Padding(\n        padding: const EdgeInsets.all(24),\n        child: Form(\n          key: _formKey,\n          child: Column(\n            crossAxisAlignment: CrossAxisAlignment.stretch,\n            children: [\n              TextFormField(\n                controller: _namaController,\n                decoration: const InputDecoration(\n                  labelText: 'Nama kamu',\n                  border: OutlineInputBorder(),\n                ),\n                validator: (nilai) {\n                  if (nilai == null || nilai.trim().isEmpty) {\n                    return 'Nama tidak boleh kosong';\n                  }\n                  return null;\n                },\n              ),\n              const SizedBox(height: 16),\n              ElevatedButton(\n                onPressed: () {\n                  if (_formKey.currentState!.validate()) {\n                    setState(() {\n                      _pesan = 'Halo, \${_namaController.text.trim()}! '\n                          'Selamat belajar Flutter.';\n                    });\n                  }\n                },\n                child: const Text('Kirim'),\n              ),\n              const SizedBox(height: 24),\n              Text(_pesan, style: const TextStyle(fontSize: 18)),\n            ],\n          ),\n        ),\n      ),\n    );\n  }\n}",
      goal: "Membuat form pertamamu: kolom isian nama dengan validasi — kosong ditolak dengan pesan merah, terisi menampilkan pesan sapaan.",
      explain: [
        "FormSederhana adalah StatefulWidget karena pesan sapaan berubah sesudah tombol ditekan.",
        "_formKey = GlobalKey<FormState>() adalah kunci untuk memeriksa semua kolom di dalam Form sekaligus.",
        "_namaController = TextEditingController() memegang teks yang diketik pengguna di kolom nama.",
        "TextFormField adalah kolom isian yang bisa divalidasi; validator menerima nilai dan mengembalikan teks error atau null bila benar.",
        "validator menolak nama kosong (termasuk spasi saja, karena .trim() membuang spasi di tepi).",
        "_formKey.currentState!.validate() menjalankan semua validator; hanya bila lolos, setState mengisi _pesan sapaan.",
        "dispose() membuang controller saat halaman ditutup agar tidak bocor memori — biasakan selalu ada.",
      ],
      steps: [
        "Di laptop, buat proyek: flutter create form_sederhana lalu masuk foldernya.",
        "Buka lib/main.dart, ganti isinya dengan kode di atas, simpan.",
        "Jalankan flutter run, tekan Kirim saat kosong, lalu isi namamu dan tekan Kirim lagi.",
      ],
      runCommand: "flutter run",
      expected: "Menekan Kirim saat nama kosong menampilkan tulisan merah \"Nama tidak boleh kosong\". Mengisi nama, misalnya Danryu, lalu Kirim menampilkan \"Halo, Danryu! Selamat belajar Flutter.\"",
      challenge: "Tambahkan kolom kedua \"Kota\" dengan validasi yang sama, lalu sapaan menjadi \"Halo, Danryu dari Jakarta!\".",
    ),
    CodeExample(
      id: "aplikasi-catatan",
      step: 6,
      title: "Proyek Mini: Aplikasi Catatan",
      titleEn: "Mini Project: Notes App",
      level: "Proyek Mini",
      levelEn: "Mini Project",
      summary: "Proyek mini Flutter: tambah, tampil, dan hapus catatan dalam satu layar (data masih di memori).",
      summaryEn: "Flutter mini project: add, show, and delete notes on one screen (data lives in memory).",
      file: "main.dart",
      code: "import 'package:flutter/material.dart';\n\nvoid main() {\n  runApp(const MyApp());\n}\n\nclass MyApp extends StatelessWidget {\n  const MyApp({super.key});\n  @override\n  Widget build(BuildContext context) {\n    return const MaterialApp(home: AplikasiCatatan());\n  }\n}\n\nclass AplikasiCatatan extends StatefulWidget {\n  const AplikasiCatatan({super.key});\n  @override\n  State<AplikasiCatatan> createState() => _AplikasiCatatanState();\n}\n\nclass _AplikasiCatatanState extends State<AplikasiCatatan> {\n  final _controller = TextEditingController();\n  final List<String> _catatan = ['Belajar Flutter', 'Praktik di laptop'];\n\n  @override\n  void dispose() {\n    _controller.dispose();\n    super.dispose();\n  }\n\n  void _tambah() {\n    final teks = _controller.text.trim();\n    if (teks.isEmpty) return;\n    setState(() {\n      _catatan.add(teks);\n      _controller.clear();\n    });\n  }\n\n  @override\n  Widget build(BuildContext context) {\n    return Scaffold(\n      appBar: AppBar(title: const Text('Catatan Saya')),\n      body: Column(\n        children: [\n          Padding(\n            padding: const EdgeInsets.all(16),\n            child: Row(\n              children: [\n                Expanded(\n                  child: TextField(\n                    controller: _controller,\n                    decoration: const InputDecoration(\n                      hintText: 'Tulis catatan baru',\n                      border: OutlineInputBorder(),\n                    ),\n                  ),\n                ),\n                const SizedBox(width: 12),\n                ElevatedButton(\n                  onPressed: _tambah,\n                  child: const Text('Tambah'),\n                ),\n              ],\n            ),\n          ),\n          Expanded(\n            child: _catatan.isEmpty\n                ? const Center(child: Text('Belum ada catatan.'))\n                : ListView.builder(\n                    itemCount: _catatan.length,\n                    itemBuilder: (context, i) {\n                      return ListTile(\n                        leading: const Icon(Icons.sticky_note_2_outlined),\n                        title: Text(_catatan[i]),\n                        trailing: IconButton(\n                          icon: const Icon(Icons.delete_outline),\n                          onPressed: () {\n                            setState(() {\n                              _catatan.removeAt(i);\n                            });\n                          },\n                        ),\n                      );\n                    },\n                  ),\n          ),\n        ],\n      ),\n    );\n  }\n}",
      goal: "Proyek mini pertamamu yang utuh di Flutter: aplikasi catatan satu layar — ketik catatan, tekan Tambah, catatan muncul di daftar dan bisa dihapus. Data masih di memori, jadi hilang saat aplikasi ditutup; menyimpan permanen adalah tangga berikutnya di luar daftar ini.",
      explain: [
        "_catatan adalah List<String> state aplikasi, dimulai dengan dua catatan contoh.",
        "_controller memegang teks kolom isian; _tambah() membaca, memeriksa tidak kosong, lalu menambahkannya.",
        "setState(() { _catatan.add(teks); }) mengubah data sekaligus menggambar ulang daftar — pola yang sama seperti penghitung tap.",
        "_controller.clear() mengosongkan kolom sesudah catatan ditambah, siap untuk catatan berikutnya.",
        "Expanded membuat daftar mengisi sisa layar di bawah baris isian.",
        "ListView.builder menggambar satu ListTile per catatan; itemCount mengikuti panjang list.",
        "Tombol hapus menjalankan _catatan.removeAt(i) di dalam setState; bila list kosong, tampil tulisan \"Belum ada catatan.\"",
      ],
      steps: [
        "Di laptop, buat proyek: flutter create aplikasi_catatan lalu masuk foldernya.",
        "Buka lib/main.dart, ganti isinya dengan kode di atas, simpan.",
        "Jalankan flutter run, tambah catatan baru, lalu hapus salah satunya dengan ikon tong sampah.",
      ],
      runCommand: "flutter run",
      expected: "Layar Catatan Saya dengan kolom isian, tombol Tambah, dan dua catatan awal. Menambah catatan menampilkannya di daftar; ikon tong sampah menghapusnya; menghapus semua menampilkan \"Belum ada catatan.\"",
      challenge: "Tampilkan jumlah catatan di AppBar, misalnya judul menjadi \"Catatan Saya (3)\", dan cegah catatan yang sama persis ditambah dua kali.",
    ),
  ],
  'java': [
    CodeExample(
      id: 'hello',
      title: 'Proyek Pertama: Hello World',
      level: 'Pemula',
      file: 'HelloWorld.java',
      code: 'public class HelloWorld {\n    public static void main(String[] args) {\n        System.out.println("Hello, World!");\n    }\n}',
      goal: 'Program pertamamu di Java: mencetak Hello, World! ke terminal, sekaligus kenalan dengan class dan method main.',
      explain: [
        'public class HelloWorld adalah wadah program; nama file wajib sama: HelloWorld.java.',
        'public static void main(String[] args) adalah pintu masuk — Java mulai dari sini.',
        'System.out.println(...) mencetak teks lalu pindah baris.',
        'Setiap perintah di Java diakhiri titik koma ; dan kurung kurawal { } menandai blok.',
      ],
      steps: [
        'Di laptop, buat file baru bernama HelloWorld.java (huruf besar-kecil harus persis).',
        'Isi file dengan kode di atas, lalu simpan.',
        'Di terminal folder itu, kompilasi lalu jalankan dengan perintah di bawah.',
      ],
      runCommand: 'javac HelloWorld.java && java HelloWorld',
      expected: 'Hello, World!',
      challenge: 'Ubah teksnya jadi namamu, misalnya System.out.println("Hello, Danryu!");, simpan, kompilasi dan jalankan lagi.',
    ),
    CodeExample(
      id: 'kalkulator-nilai',
      step: 2,
      title: 'Tangga 2: Kalkulator Nilai',
      titleEn: 'Step 2: Grade Calculator',
      level: 'Pemula+',
      levelEn: 'Beginner+',
      summary: 'Variabel + if/else: ubah nilai angka jadi huruf A–E dan tentukan lulus atau tidak.',
      summaryEn: 'Variables + if/else: turn a numeric score into an A–E grade and decide pass or fail.',
      file: 'KalkulatorNilai.java',
      code: 'public class KalkulatorNilai {\n    public static void main(String[] args) {\n        int nilai = 82;\n        String huruf;\n\n        if (nilai >= 90) {\n            huruf = "A";\n        } else if (nilai >= 80) {\n            huruf = "B";\n        } else if (nilai >= 70) {\n            huruf = "C";\n        } else if (nilai >= 60) {\n            huruf = "D";\n        } else {\n            huruf = "E";\n        }\n\n        String status = nilai >= 70 ? "Lulus" : "Tidak lulus";\n\n        System.out.println("Nilai: " + nilai);\n        System.out.println("Huruf: " + huruf);\n        System.out.println("Status: " + status);\n    }\n}',
      goal: 'Mengubah nilai angka menjadi huruf A–E dengan rangkaian if / else if / else, lalu menentukan status lulus (nilai 70 ke atas).',
      explain: [
        'int nilai = 82 menyimpan nilai angka; String huruf disiapkan untuk menampung hasil hurufnya.',
        'if memeriksa dari batas tertinggi: 82 tidak mencapai 90, jadi lanjut ke else if berikutnya.',
        '82 >= 80 benar, maka huruf = "B" dan sisa cabang di bawahnya dilewati.',
        'Batasnya: A mulai 90, B mulai 80, C mulai 70, D mulai 60, di bawah 60 adalah E.',
        'nilai >= 70 ? "Lulus" : "Tidak lulus" adalah if singkat (ternary): pilih teks pertama bila benar, teks kedua bila salah.',
        'Tanda + menggabungkan teks dengan nilai variabel saat dicetak println.',
      ],
      steps: [
        'Di laptop, buat file baru bernama KalkulatorNilai.java (huruf besar-kecil harus persis).',
        'Isi file dengan kode di atas, lalu simpan.',
        'Di terminal folder itu, kompilasi lalu jalankan dengan perintah di bawah.',
        'Coba ganti nilai jadi 95, 65, dan 40, jalankan lagi tiap kali.',
      ],
      runCommand: 'javac KalkulatorNilai.java && java KalkulatorNilai',
      expected: 'Nilai: 82\nHuruf: B\nStatus: Lulus',
      challenge: 'Ubah nilai jadi 58 dan tebak dulu huruf serta statusnya sebelum menjalankan. Lalu ubah batas lulus dari 70 menjadi 75 dan lihat bedanya pada nilai 72.',
    ),
    CodeExample(
      id: 'kasir-sederhana',
      step: 3,
      title: 'Tangga 3: Kasir Sederhana',
      titleEn: 'Step 3: Simple Cashier',
      level: 'Menengah',
      levelEn: 'Intermediate',
      summary: 'Scanner + perulangan: ketik harga barang berulang sampai 0, program menampilkan jumlah barang dan total.',
      summaryEn: 'Scanner + loop: type item prices repeatedly until 0, and the program shows the item count and total.',
      file: 'KasirSederhana.java',
      code: 'import java.util.Scanner;\n\npublic class KasirSederhana {\n    public static void main(String[] args) {\n        Scanner input = new Scanner(System.in);\n        int total = 0;\n        int jumlahBarang = 0;\n\n        System.out.println("Ketik harga barang satu per satu, ketik 0 untuk selesai.");\n\n        while (true) {\n            System.out.print("Harga barang: ");\n            int harga = input.nextInt();\n\n            if (harga == 0) {\n                break;\n            }\n\n            total += harga;\n            jumlahBarang++;\n        }\n\n        System.out.println("Jumlah barang: " + jumlahBarang);\n        System.out.println("Total bayar: Rp" + total);\n        input.close();\n    }\n}',
      goal: 'Membuat kasir sederhana yang membaca harga barang dari ketikanmu berulang kali, berhenti saat kamu mengetik 0, lalu menampilkan jumlah barang dan total bayar.',
      explain: [
        'import java.util.Scanner mengambil alat baca ketikan; new Scanner(System.in) membaca dari keyboard.',
        'total dan jumlahBarang mulai dari 0 sebagai penampung yang bertambah tiap barang.',
        'while (true) mengulang terus; System.out.print menampilkan prompt tanpa pindah baris.',
        'input.nextInt() menunggu kamu mengetik angka lalu Enter, hasilnya disimpan di harga.',
        'if (harga == 0) break; — angka 0 adalah tanda selesai, perulangan berhenti dan 0 tidak ikut dihitung.',
        'total += harga menambahkan harga ke total; jumlahBarang++ menambah hitungan barang satu.',
        'Sesudah perulangan, jumlah barang dan total dicetak; input.close() menutup Scanner dengan rapi.',
      ],
      steps: [
        'Di laptop, buat file baru bernama KasirSederhana.java (huruf besar-kecil harus persis).',
        'Isi file dengan kode di atas, lalu simpan.',
        'Di terminal folder itu, kompilasi lalu jalankan dengan perintah di bawah.',
        'Ketik harga satu per satu (misalnya 15000, 12000, 8000), akhiri dengan 0.',
      ],
      runCommand: 'javac KasirSederhana.java && java KasirSederhana',
      expected: 'Ketik harga barang satu per satu, ketik 0 untuk selesai.\nHarga barang: 15000\nHarga barang: 12000\nHarga barang: 8000\nHarga barang: 0\nJumlah barang: 3\nTotal bayar: Rp35000',
      challenge: 'Tambahkan diskon 10% bila total di atas Rp100000: cetak baris Diskon dan Total setelah diskon. Uji dengan harga 60000 dan 50000.',
    ),
    CodeExample(
      id: "daftar-nama",
      step: 4,
      title: "Tangga 4: Daftar Nama",
      titleEn: "Step 4: Name List",
      level: "Menengah+",
      levelEn: "Intermediate+",
      summary: "Array + for: cari nama di daftar dan hitung nama yang diawali huruf tertentu.",
      summaryEn: "Array + for: search a name in the list and count names starting with a given letter.",
      file: "DaftarNama.java",
      code: "import java.util.Scanner;\n\npublic class DaftarNama {\n    public static void main(String[] args) {\n        String[] nama = {\"Andi\", \"Budi\", \"Citra\", \"Dewi\", \"Andini\", \"Eko\"};\n        Scanner input = new Scanner(System.in);\n\n        System.out.print(\"Cari nama: \");\n        String cari = input.nextLine();\n        boolean ketemu = false;\n        for (String n : nama) {\n            if (n.equalsIgnoreCase(cari)) {\n                ketemu = true;\n            }\n        }\n        System.out.println(ketemu ? cari + \" ada di daftar.\" : cari + \" tidak ada.\");\n\n        System.out.print(\"Hitung nama berawalan huruf: \");\n        String huruf = input.nextLine();\n        int jumlah = 0;\n        for (String n : nama) {\n            if (n.toLowerCase().startsWith(huruf.toLowerCase())) {\n                jumlah++;\n            }\n        }\n        System.out.println(\"Nama berawalan \" + huruf + \": \" + jumlah);\n        input.close();\n    }\n}",
      goal: "Mengolah daftar nama dengan array: mencari apakah sebuah nama ada, dan menghitung berapa nama yang diawali huruf tertentu.",
      explain: [
        "String[] nama = {...} adalah array berisi enam nama; nama[0] adalah \"Andi\".",
        "for (String n : nama) adalah for-each: berjalan melewati tiap nama tanpa perlu indeks.",
        "n.equalsIgnoreCase(cari) membandingkan teks tanpa peduli huruf besar-kecil; untuk String jangan memakai ==.",
        "boolean ketemu mulai false dan jadi true bila nama ditemukan; sesudah perulangan, hasilnya dicetak.",
        "input.nextLine() membaca satu baris ketikan utuh, cocok untuk nama dan huruf.",
        "n.toLowerCase().startsWith(huruf.toLowerCase()) memeriksa awalan nama, sama-sama dijadikan huruf kecil dulu.",
        "jumlah++ menghitung nama yang cocok; untuk huruf A hasilnya 2 (Andi dan Andini).",
      ],
      steps: [
        "Di laptop, buat file DaftarNama.java, isi kode di atas, simpan.",
        "Kompilasi dan jalankan dengan perintah di bawah.",
        "Ketik Citra untuk pencarian, lalu A untuk huruf awalan.",
      ],
      runCommand: "javac DaftarNama.java && java DaftarNama",
      expected: "Cari nama: Citra\nCitra ada di daftar.\nHitung nama berawalan huruf: A\nNama berawalan A: 2",
      challenge: "Tambahkan nama \"Bambang\" dan \"bella\" ke array, lalu cari \"bella\" dan hitung awalan B — pastikan hasilnya 3.",
    ),
    CodeExample(
      id: "rekening-bank",
      step: 5,
      title: "Tangga 5: Rekening Bank",
      titleEn: "Step 5: Bank Account",
      level: "Lanjutan",
      levelEn: "Advanced",
      summary: "Class & objek: saldo, setor, tarik yang ditolak bila saldo kurang, dan riwayat transaksi.",
      summaryEn: "Classes & objects: balance, deposits, withdrawals rejected when funds are short, and a transaction history.",
      file: "RekeningBank.java",
      code: "import java.util.ArrayList;\n\nclass Rekening {\n    String pemilik;\n    int saldo;\n    ArrayList<String> riwayat = new ArrayList<>();\n\n    Rekening(String pemilik, int saldoAwal) {\n        this.pemilik = pemilik;\n        this.saldo = saldoAwal;\n        riwayat.add(\"Saldo awal Rp\" + saldoAwal);\n    }\n\n    void setor(int jumlah) {\n        saldo += jumlah;\n        riwayat.add(\"Setor Rp\" + jumlah);\n    }\n\n    void tarik(int jumlah) {\n        if (jumlah > saldo) {\n            System.out.println(\"Tarik Rp\" + jumlah + \" ditolak: saldo kurang.\");\n            return;\n        }\n        saldo -= jumlah;\n        riwayat.add(\"Tarik Rp\" + jumlah);\n    }\n\n    void tampilkan() {\n        System.out.println(\"Pemilik: \" + pemilik);\n        for (String r : riwayat) {\n            System.out.println(\"- \" + r);\n        }\n        System.out.println(\"Saldo akhir: Rp\" + saldo);\n    }\n}\n\npublic class RekeningBank {\n    public static void main(String[] args) {\n        Rekening rekening = new Rekening(\"Danryu\", 100000);\n        rekening.setor(50000);\n        rekening.tarik(30000);\n        rekening.tarik(200000);\n        rekening.tampilkan();\n    }\n}",
      goal: "Membuat class Rekening pertamamu: objeknya menyimpan pemilik, saldo, dan riwayat, dengan method setor dan tarik yang menjaga saldo tidak minus.",
      explain: [
        "class Rekening adalah cetakan; new Rekening(\"Danryu\", 100000) membuat satu objek rekening dari cetakan itu.",
        "Field pemilik, saldo, dan riwayat adalah data milik tiap objek; riwayat berupa ArrayList<String> yang bisa bertambah.",
        "Konstruktor Rekening(...) berjalan saat objek dibuat; this.pemilik membedakan field dari parameter bernama sama.",
        "Method setor(int jumlah) menambah saldo dan mencatatnya ke riwayat.",
        "Method tarik memeriksa dulu: bila jumlah > saldo, cetak penolakan dan return — saldo tidak berubah.",
        "tampilkan() mencetak pemilik, semua riwayat dengan for-each, lalu saldo akhir.",
        "Satu file boleh berisi dua class; yang public wajib sama dengan nama file: RekeningBank.java.",
      ],
      steps: [
        "Di laptop, buat file RekeningBank.java, isi kode di atas, simpan.",
        "Kompilasi dan jalankan dengan perintah di bawah.",
        "Perhatikan tarik 200000 ditolak karena saldo hanya 120000.",
      ],
      runCommand: "javac RekeningBank.java && java RekeningBank",
      expected: "Tarik Rp200000 ditolak: saldo kurang.\nPemilik: Danryu\n- Saldo awal Rp100000\n- Setor Rp50000\n- Tarik Rp30000\nSaldo akhir: Rp120000",
      challenge: "Buat rekening kedua milik \"Sinta\" saldo 75000, setor 25000, tarik 40000, lalu tampilkan keduanya.",
    ),
    CodeExample(
      id: "perpustakaan-mini",
      step: 6,
      title: "Proyek Mini: Perpustakaan Mini",
      titleEn: "Mini Project: Mini Library",
      level: "Proyek Mini",
      levelEn: "Mini Project",
      summary: "Proyek mini Java: ArrayList buku, tambah buku, pinjam dan kembalikan, tampilkan yang tersedia.",
      summaryEn: "Java mini project: an ArrayList of books — add, borrow, return, and show what is available.",
      file: "PerpustakaanMini.java",
      code: "import java.util.ArrayList;\n\nclass Buku {\n    String judul;\n    boolean dipinjam = false;\n\n    Buku(String judul) {\n        this.judul = judul;\n    }\n}\n\npublic class PerpustakaanMini {\n    static void tampilTersedia(ArrayList<Buku> rak) {\n        System.out.println(\"Buku tersedia:\");\n        for (Buku b : rak) {\n            if (!b.dipinjam) {\n                System.out.println(\"- \" + b.judul);\n            }\n        }\n    }\n\n    public static void main(String[] args) {\n        ArrayList<Buku> rak = new ArrayList<>();\n        rak.add(new Buku(\"Belajar Java\"));\n        rak.add(new Buku(\"Algoritma Dasar\"));\n        rak.add(new Buku(\"Basis Data\"));\n        rak.add(new Buku(\"Pemrograman Web\"));\n\n        rak.get(1).dipinjam = true;\n        System.out.println(\"Algoritma Dasar dipinjam.\");\n        tampilTersedia(rak);\n\n        rak.get(1).dipinjam = false;\n        System.out.println(\"Algoritma Dasar dikembalikan.\");\n        tampilTersedia(rak);\n    }\n}",
      goal: "Proyek mini pertamamu yang utuh di Java: perpustakaan kecil berisi daftar buku yang bisa dipinjam dan dikembalikan, dengan daftar buku tersedia yang selalu mutakhir.",
      explain: [
        "class Buku menyimpan judul dan status dipinjam (boolean, mulai false = tersedia).",
        "ArrayList<Buku> rak adalah daftar yang bisa bertambah; rak.add(new Buku(...)) memasukkan buku baru.",
        "rak.get(1) mengambil buku kedua (indeks mulai 0), yaitu Algoritma Dasar.",
        "Mengubah rak.get(1).dipinjam = true menandai buku itu sedang dipinjam.",
        "Method static tampilTersedia berjalan melewati rak dan hanya mencetak buku yang !dipinjam (tidak dipinjam).",
        "Mengembalikan buku cukup mengeset dipinjam = false, lalu daftar tersedia dicetak lagi.",
        "Pola ini — data di objek, daftar di ArrayList, aksi mengubah status — adalah fondasi aplikasi CRUD sungguhan.",
      ],
      steps: [
        "Di laptop, buat file PerpustakaanMini.java, isi kode di atas, simpan.",
        "Kompilasi dan jalankan dengan perintah di bawah.",
        "Perhatikan Algoritma Dasar hilang dari daftar saat dipinjam dan kembali sesudah dikembalikan.",
      ],
      runCommand: "javac PerpustakaanMini.java && java PerpustakaanMini",
      expected: "Algoritma Dasar dipinjam.\nBuku tersedia:\n- Belajar Java\n- Basis Data\n- Pemrograman Web\nAlgoritma Dasar dikembalikan.\nBuku tersedia:\n- Belajar Java\n- Algoritma Dasar\n- Basis Data\n- Pemrograman Web",
      challenge: "Tambahkan method pinjam(rak, judul) yang mencari buku berdasarkan judul dan menolak bila sedang dipinjam.",
    ),
  ],
  'javascript': [
    CodeExample(
      id: 'hello',
      title: 'Proyek Pertama: Hello World',
      level: 'Pemula',
      file: 'hello.js',
      code: 'console.log("Hello, World!");',
      goal: 'Program pertamamu di JavaScript: menampilkan tulisan ke konsol, dasar untuk web interaktif nanti.',
      explain: [
        'console.log(...) adalah perintah JavaScript untuk menampilkan sesuatu ke konsol.',
        '"Hello, World!" adalah teks (string) di dalam tanda kutip.',
        'Titik koma ; menandai akhir perintah — biasakan selalu memakainya.',
      ],
      steps: [
        'Di laptop, buat file baru bernama hello.js.',
        'Isi file dengan kode di atas, lalu simpan.',
        'Buka terminal di folder file itu dan jalankan perintah run di bawah (butuh Node.js).',
      ],
      runCommand: 'node hello.js',
      expected: 'Hello, World!',
      challenge: 'Ubah teksnya jadi namamu, misalnya console.log("Hello, Danryu!");, simpan, lalu jalankan lagi.',
    ),
    CodeExample(
      id: 'struk-belanja-web',
      step: 2,
      title: 'Tangga 2: Struk Belanja Web',
      titleEn: 'Step 2: Web Shopping Receipt',
      level: 'Pemula+',
      levelEn: 'Beginner+',
      summary: 'Template literal: hitung total belanja lalu tampilkan langsung di halaman web, bukan konsol.',
      summaryEn: 'Template literals: calculate a shopping total and show it directly on a web page, not the console.',
      file: 'index.html',
      code: '<!DOCTYPE html>\n<html lang="id">\n<head>\n  <meta charset="UTF-8">\n  <title>Struk Belanja</title>\n</head>\n<body>\n  <h1>Struk Belanja</h1>\n  <p id="struk"></p>\n\n  <script>\n    const hargaKopi = 15000;\n    const jumlahKopi = 2;\n    const hargaRoti = 12000;\n\n    const total = hargaKopi * jumlahKopi + hargaRoti;\n    const diskon = total * 10 / 100;\n    const bayar = total - diskon;\n\n    document.getElementById("struk").textContent =\n      `Total Rp\${total} - diskon Rp\${diskon} = bayar Rp\${bayar}`;\n  </script>\n</body>\n</html>',
      goal: 'Membuat halaman web pertama yang menghitung sendiri: JavaScript menghitung total, diskon 10%, dan bayar, lalu template literal menampilkannya langsung di halaman.',
      explain: [
        '<p id="struk"></p> adalah paragraf kosong berlabel id "struk" — tempat hasil akan ditulis.',
        'Kode JavaScript tinggal di dalam <script> ... </script> di halaman yang sama.',
        'const menyimpan harga yang tetap; total = 15000 * 2 + 12000 = 42000.',
        'diskon = total * 10 / 100 menghasilkan 4200, bayar = 42000 - 4200 = 37800.',
        'document.getElementById("struk") mencari elemen ber-id struk; id di HTML dan di JavaScript wajib sama persis.',
        '.textContent = ... mengisi teks elemen itu dengan template literal backtick, variabel disisipkan lewat \${...}.',
      ],
      steps: [
        'Di laptop, buat file baru bernama index.html.',
        'Isi file dengan kode di atas, lalu simpan.',
        'Klik dua kali file index.html agar terbuka di browser.',
        'Lihat tulisan struk di bawah judul; ubah harga lalu refresh halaman untuk melihat hasil baru.',
      ],
      runCommand: 'Buka index.html di browser',
      expected: 'Di halaman tampil judul Struk Belanja dan tulisan: Total Rp42000 - diskon Rp4200 = bayar Rp37800',
      challenge: 'Tambahkan barang ketiga, misalnya const hargaTeh = 8000, masukkan ke total, simpan, lalu refresh browser dan periksa angka barunya.',
    ),
    CodeExample(
      id: 'tombol-penghitung',
      step: 3,
      title: 'Tangga 3: Tombol Penghitung',
      titleEn: 'Step 3: Counter Button',
      level: 'Menengah',
      levelEn: 'Intermediate',
      summary: 'DOM + event click: klik tombol untuk menaikkan angka, reset untuk mengulang, warna berubah di 10 klik.',
      summaryEn: 'DOM + click events: click a button to raise the number, reset to start over, color changes at 10 clicks.',
      file: 'index.html',
      code: '<!DOCTYPE html>\n<html lang="id">\n<head>\n  <meta charset="UTF-8">\n  <title>Tombol Penghitung</title>\n</head>\n<body>\n  <h1>Tombol Penghitung</h1>\n  <p id="angka" style="font-size: 48px;">0</p>\n  <button id="tambah">Tambah +1</button>\n  <button id="reset">Reset</button>\n\n  <script>\n    let angka = 0;\n    const tampil = document.getElementById("angka");\n\n    document.getElementById("tambah").addEventListener("click", function () {\n      angka++;\n      tampil.textContent = angka;\n      tampil.style.color = angka >= 10 ? "orange" : "black";\n    });\n\n    document.getElementById("reset").addEventListener("click", function () {\n      angka = 0;\n      tampil.textContent = angka;\n      tampil.style.color = "black";\n    });\n  </script>\n</body>\n</html>',
      goal: 'Membuat halaman web yang bereaksi saat diklik: tombol Tambah menaikkan angka besar di halaman, angka berubah oranye di 10, dan tombol Reset mengembalikannya ke 0.',
      explain: [
        '<p id="angka"> adalah tempat angka ditampilkan; dua <button> ber-id tambah dan reset adalah tombolnya.',
        'let angka = 0 memakai let (bukan const) karena nilainya akan berubah-ubah.',
        'const tampil menyimpan elemen angka agar tidak dicari berulang kali; id di HTML dan JavaScript wajib sama persis.',
        'addEventListener("click", function () { ... }) menjalankan isi fungsi setiap tombol diklik — inilah event.',
        'angka++ menambah satu, lalu tampil.textContent = angka menulis nilai baru ke halaman.',
        'tampil.style.color memilih "orange" mulai angka 10 dan "black" di bawahnya dengan if singkat (ternary).',
        'Tombol Reset mengembalikan angka ke 0, teks, dan warnanya sekaligus.',
      ],
      steps: [
        'Di laptop, buat file baru bernama index.html.',
        'Isi file dengan kode di atas, lalu simpan.',
        'Klik dua kali file index.html agar terbuka di browser.',
        'Klik Tambah +1 sepuluh kali dan lihat angkanya berubah oranye; klik Reset untuk kembali ke 0.',
      ],
      runCommand: 'Buka index.html di browser',
      expected: 'Di halaman tampil judul Tombol Penghitung, angka 0 besar, dan tombol Tambah +1 serta Reset. Sesudah 10 klik Tambah angkanya 10 dan berwarna oranye; klik Reset mengembalikannya ke 0 hitam.',
      challenge: 'Tambahkan tombol "Kurang -1" ber-id kurang yang mengurangi angka, dan buat angka berubah merah bila negatif.',
    ),
    CodeExample(
      id: "daftar-tugas",
      step: 4,
      title: "Tangga 4: Daftar Tugas",
      titleEn: "Step 4: To-Do List",
      level: "Menengah+",
      levelEn: "Intermediate+",
      summary: "Array + DOM: tambah tugas dari input, klik tugas untuk mencoret selesai, hapus dengan tombol.",
      summaryEn: "Array + DOM: add tasks from an input, click a task to strike it through, delete with a button.",
      file: "index.html",
      code: "<!DOCTYPE html>\n<html lang=\"id\">\n<head>\n  <meta charset=\"UTF-8\">\n  <title>Daftar Tugas</title>\n</head>\n<body>\n  <h1>Daftar Tugas</h1>\n  <input id=\"input-tugas\" placeholder=\"Tulis tugas baru\">\n  <button id=\"tambah\">Tambah</button>\n  <ul id=\"daftar\"></ul>\n\n  <script>\n    const tugas = [\"Belajar JavaScript\", \"Praktik di laptop\"];\n    const daftar = document.getElementById(\"daftar\");\n    const input = document.getElementById(\"input-tugas\");\n\n    function tampilkan() {\n      daftar.innerHTML = \"\";\n      tugas.forEach(function (teks, i) {\n        const li = document.createElement(\"li\");\n        li.textContent = teks;\n        li.addEventListener(\"click\", function () {\n          li.style.textDecoration =\n            li.style.textDecoration === \"line-through\" ? \"\" : \"line-through\";\n        });\n        const hapus = document.createElement(\"button\");\n        hapus.textContent = \"Hapus\";\n        hapus.addEventListener(\"click\", function () {\n          tugas.splice(i, 1);\n          tampilkan();\n        });\n        li.appendChild(hapus);\n        daftar.appendChild(li);\n      });\n    }\n\n    document.getElementById(\"tambah\").addEventListener(\"click\", function () {\n      const teks = input.value.trim();\n      if (teks === \"\") return;\n      tugas.push(teks);\n      input.value = \"\";\n      tampilkan();\n    });\n\n    tampilkan();\n  </script>\n</body>\n</html>",
      goal: "Membuat aplikasi daftar tugas di browser: tugas tersimpan di array, ditampilkan ke halaman, bisa ditambah, dicoret selesai, dan dihapus.",
      explain: [
        "const tugas adalah array berisi dua tugas awal; inilah data aplikasimu, halaman hanya menampilkannya.",
        "Fungsi tampilkan() menggambar ulang seluruh daftar dari array setiap ada perubahan — pola penting aplikasi web.",
        "daftar.innerHTML = \"\" mengosongkan daftar lama sebelum digambar ulang, agar tidak dobel.",
        "tugas.forEach(function (teks, i) {...}) berjalan untuk tiap tugas beserta indeksnya.",
        "document.createElement(\"li\") membuat elemen daftar baru; klik padanya mencoret teks (line-through) atau membatalkan coretan.",
        "Tombol Hapus memakai tugas.splice(i, 1) untuk membuang tugas dari array, lalu tampilkan() menggambar ulang.",
        "Tombol Tambah membaca input.value, menolak kosong dengan trim(), push ke array, mengosongkan input, lalu tampilkan().",
      ],
      steps: [
        "Di laptop, buat file index.html, isi kode di atas, simpan.",
        "Klik dua kali file agar terbuka di browser.",
        "Tambah tugas baru, klik tugas untuk mencoret, hapus satu tugas dengan tombolnya.",
      ],
      runCommand: "Buka index.html di browser",
      expected: "Daftar berisi \"Belajar JavaScript\" dan \"Praktik di laptop\", masing-masing dengan tombol Hapus. Menambah \"Beli kopi\" menampilkannya sebagai tugas ketiga; klik tugas mencoretnya; tombol Hapus membuangnya dari daftar.",
      challenge: "Tampilkan jumlah tugas belum selesai di bawah daftar, misalnya \"2 tugas belum selesai\", yang berubah saat tugas dicoret/dihapus.",
    ),
    CodeExample(
      id: "data-json",
      step: 5,
      title: "Tangga 5: Data dari JSON",
      titleEn: "Step 5: Data from JSON",
      level: "Lanjutan",
      levelEn: "Advanced",
      summary: "Object + JSON.parse/stringify: tampilkan daftar produk dari data JSON, saring yang di bawah Rp20000.",
      summaryEn: "Objects + JSON.parse/stringify: show a product list from JSON data, filtered under Rp20000.",
      file: "index.html",
      code: "<!DOCTYPE html>\n<html lang=\"id\">\n<head>\n  <meta charset=\"UTF-8\">\n  <title>Data Produk JSON</title>\n</head>\n<body>\n  <h1>Produk di Bawah Rp20000</h1>\n  <ul id=\"daftar\"></ul>\n\n  <script>\n    const teksJson = `[\n      {\"nama\": \"Kopi\", \"harga\": 15000},\n      {\"nama\": \"Roti\", \"harga\": 12000},\n      {\"nama\": \"Tas\", \"harga\": 85000},\n      {\"nama\": \"Susu\", \"harga\": 10000}\n    ]`;\n\n    const produk = JSON.parse(teksJson);\n    const murah = produk.filter(function (p) {\n      return p.harga < 20000;\n    });\n\n    const daftar = document.getElementById(\"daftar\");\n    murah.forEach(function (p) {\n      const li = document.createElement(\"li\");\n      li.textContent = `\${p.nama} - Rp\${p.harga}`;\n      daftar.appendChild(li);\n    });\n\n    console.log(JSON.stringify(murah));\n  </script>\n</body>\n</html>",
      goal: "Berkenalan dengan JSON, format data yang dipakai hampir semua aplikasi: mengubah teks JSON menjadi data JavaScript, menyaringnya, dan menampilkannya.",
      explain: [
        "teksJson adalah teks biasa berbentuk JSON: daftar produk dengan nama dan harga, seperti kiriman dari server.",
        "JSON.parse(teksJson) mengubah teks itu menjadi array berisi object yang bisa diolah JavaScript.",
        "produk.filter(...) menyaring hanya produk yang p.harga < 20000 — Tas Rp85000 tersisih.",
        "murah.forEach membuat elemen <li> untuk tiap produk murah dan menempelkannya ke daftar.",
        "Template literal `\${p.nama} - Rp\${p.harga}` menyisipkan nilai object ke teks tampilan.",
        "JSON.stringify(murah) mengubah data kembali menjadi teks JSON — buka Console browser untuk melihatnya.",
        "Pola parse → olah → tampil ini sama persis dengan cara aplikasi sungguhan mengambil data dari API.",
      ],
      steps: [
        "Di laptop, buat file index.html, isi kode di atas, simpan.",
        "Klik dua kali file agar terbuka di browser.",
        "Lihat daftar produk murah, lalu buka Console (F12) untuk melihat teks JSON hasil stringify.",
      ],
      runCommand: "Buka index.html di browser",
      expected: "Di halaman tampil daftar: Kopi - Rp15000, Roti - Rp12000, Susu - Rp10000. Tas tidak tampil karena harganya Rp85000. Di Console tampil teks JSON ketiga produk itu.",
      challenge: "Ubah batas saring jadi di bawah Rp13000 dan tebak produk mana yang tersisa sebelum refresh. Lalu tambahkan produk \"Teh\" Rp8000 ke teks JSON.",
    ),
    CodeExample(
      id: "pencari-cuaca",
      step: 6,
      title: "Proyek Mini: Pencari Cuaca Tiruan",
      titleEn: "Mini Project: Mock Weather Finder",
      level: "Proyek Mini",
      levelEn: "Mini Project",
      summary: "Proyek mini JavaScript: cari kota di data cuaca lokal, tampilkan suhu dan kondisi, kota tak dikenal ditangani.",
      summaryEn: "JavaScript mini project: look up a city in local weather data, show temperature and condition, handle unknown cities.",
      file: "index.html",
      code: "<!DOCTYPE html>\n<html lang=\"id\">\n<head>\n  <meta charset=\"UTF-8\">\n  <title>Pencari Cuaca Tiruan</title>\n</head>\n<body>\n  <h1>Pencari Cuaca Tiruan</h1>\n  <input id=\"kota\" placeholder=\"Nama kota, mis. Jakarta\">\n  <button id=\"cari\">Cari</button>\n  <p id=\"hasil\"></p>\n\n  <script>\n    const dataCuaca = {\n      \"jakarta\": { suhu: 31, kondisi: \"Cerah berawan\" },\n      \"bandung\": { suhu: 24, kondisi: \"Sejuk\" },\n      \"balikpapan\": { suhu: 30, kondisi: \"Hujan ringan\" },\n      \"osaka\": { suhu: 12, kondisi: \"Dingin\" }\n    };\n\n    document.getElementById(\"cari\").addEventListener(\"click\", function () {\n      const kota = document.getElementById(\"kota\").value.trim().toLowerCase();\n      const hasil = document.getElementById(\"hasil\");\n      const cuaca = dataCuaca[kota];\n      if (cuaca) {\n        hasil.textContent =\n          `Cuaca \${kota}: \${cuaca.suhu}°C, \${cuaca.kondisi}.`;\n      } else {\n        hasil.textContent = `Kota \"\${kota}\" tidak ditemukan di data contoh.`;\n      }\n    });\n  </script>\n</body>\n</html>",
      goal: "Proyek mini pertamamu yang utuh di JavaScript: aplikasi pencari cuaca dengan data contoh lokal — tanpa API key dan tanpa jaringan — yang menangani kota ketemu maupun tidak ketemu.",
      explain: [
        "dataCuaca adalah object: kunci nama kota huruf kecil, nilai object berisi suhu dan kondisi.",
        "Tombol Cari membaca input, .trim() membuang spasi tepi dan .toLowerCase() menyamakan huruf, jadi \"Jakarta\" dan \"jakarta\" sama.",
        "dataCuaca[kota] mengambil data kota itu; bila kota tidak ada, hasilnya undefined.",
        "if (cuaca) memeriksa data ditemukan; template literal menampilkan suhu dan kondisinya.",
        "else menangani kota tidak ditemukan dengan pesan jelas, bukan halaman kosong atau error.",
        "Struktur ini meniru aplikasi cuaca sungguhan; bedanya data sungguhan datang dari API lewat fetch, yang jadi langkah belajarmu berikutnya.",
      ],
      steps: [
        "Di laptop, buat file index.html, isi kode di atas, simpan.",
        "Klik dua kali file agar terbuka di browser.",
        "Cari Jakarta, Bandung, Balikpapan, Osaka — lalu coba kota karangan seperti Atlantis.",
      ],
      runCommand: "Buka index.html di browser",
      expected: "Mencari Jakarta menampilkan: Cuaca jakarta: 31°C, Cerah berawan. Mencari Atlantis menampilkan: Kota \"atlantis\" tidak ditemukan di data contoh.",
      challenge: "Tambahkan kota tempat tinggalmu ke dataCuaca, lalu tampilkan juga daftar semua kota yang tersedia di bawah kolom pencarian.",
    ),
  ],
  'rust': [
    CodeExample(
      id: 'hello',
      title: 'Proyek Pertama: Hello World',
      level: 'Pemula',
      file: 'main.rs',
      code: 'fn main() {\n    println!("Hello, world!");\n}',
      goal: 'Program pertamamu di Rust: mencetak Hello, world! — kecil, tapi ini program Rust sungguhan yang dikompilasi.',
      explain: [
        'fn main() adalah fungsi utama, pintu masuk setiap program Rust.',
        'println!(...) adalah macro untuk mencetak teks lalu pindah baris — perhatikan tanda serunya.',
        '"Hello, world!" adalah teksnya; perintah diakhiri titik koma ;.',
      ],
      steps: [
        'Di laptop, buat proyek: cargo new hello_world lalu masuk foldernya.',
        'Buka src/main.rs, ganti isinya dengan kode di atas, simpan.',
        'Jalankan perintah run di bawah. Alternatif tanpa Cargo: rustc main.rs lalu ./main.',
      ],
      runCommand: 'cargo run',
      expected: 'Hello, world!',
      challenge: 'Ubah teksnya jadi namamu, misalnya println!("Hello, Danryu!");, simpan, lalu cargo run lagi.',
    ),
    CodeExample(
      id: 'konverter-suhu',
      step: 2,
      title: 'Tangga 2: Konverter Suhu',
      titleEn: 'Step 2: Temperature Converter',
      level: 'Pemula+',
      levelEn: 'Beginner+',
      summary: 'Variabel + fungsi: ubah Celsius ke Fahrenheit dan sebaliknya, cetak tabel 0–100.',
      summaryEn: 'Variables + functions: convert Celsius to Fahrenheit and back, print a 0–100 table.',
      file: 'main.rs',
      code: 'fn celsius_ke_fahrenheit(c: f64) -> f64 {\n    c * 9.0 / 5.0 + 32.0\n}\n\nfn fahrenheit_ke_celsius(f: f64) -> f64 {\n    (f - 32.0) * 5.0 / 9.0\n}\n\nfn main() {\n    let mut celsius = 0;\n    while celsius <= 100 {\n        let fahrenheit = celsius_ke_fahrenheit(celsius as f64);\n        println!("{}°C = {:.1}°F", celsius, fahrenheit);\n        celsius += 10;\n    }\n\n    let balik = fahrenheit_ke_celsius(212.0);\n    println!("212°F = {:.1}°C", balik);\n}',
      goal: 'Membuat fungsi sendiri di Rust untuk mengubah suhu dua arah, lalu mencetak tabel Celsius 0 sampai 100 beserta Fahrenheit-nya.',
      explain: [
        'fn celsius_ke_fahrenheit(c: f64) -> f64 adalah fungsi: menerima angka desimal c, mengembalikan f64.',
        'Baris terakhir fungsi tanpa titik koma adalah nilai yang dikembalikan: c * 9.0 / 5.0 + 32.0.',
        'Fungsi sebaliknya mengurangi 32 dulu, lalu kali 5.0 / 9.0 — urutan kurungnya penting.',
        'let mut celsius = 0 boleh berubah karena ada mut; while mengulang selama celsius <= 100.',
        'celsius as f64 mengubah angka bulat jadi desimal agar cocok dengan parameter fungsi.',
        'println!("{}°C = {:.1}°F", ...) mencetak dengan satu angka di belakang koma; celsius += 10 naik sepuluh tiap putaran.',
      ],
      steps: [
        'Di laptop, buat proyek: cargo new konverter_suhu lalu masuk foldernya.',
        'Buka src/main.rs, ganti isinya dengan kode di atas, simpan.',
        'Jalankan perintah run di bawah.',
        'Periksa tabelnya: 0°C = 32.0°F di baris pertama dan 100°C = 212.0°F menjelang akhir.',
      ],
      runCommand: 'cargo run',
      expected: '0°C = 32.0°F\n10°C = 50.0°F\n20°C = 68.0°F\n...\n100°C = 212.0°F\n212°F = 100.0°C',
      challenge: 'Ubah celsius += 10 menjadi celsius += 5 agar tabelnya lebih rapat, lalu tambahkan baris konversi suhu badan 37°C sebelum tabel.',
    ),
    CodeExample(
      id: 'tebak-angka',
      step: 3,
      title: 'Tangga 3: Tebak Angka',
      titleEn: 'Step 3: Guess the Number',
      level: 'Menengah',
      levelEn: 'Intermediate',
      summary: 'Input + loop + match: tebak angka rahasia 1–100 dengan petunjuk terlalu besar/kecil, tanpa crate eksternal.',
      summaryEn: 'Input + loop + match: guess the secret number 1–100 with too-big/too-small hints, no external crates.',
      file: 'main.rs',
      code: 'use std::cmp::Ordering;\nuse std::io;\nuse std::time::{SystemTime, UNIX_EPOCH};\n\nfn main() {\n    let nanos = SystemTime::now()\n        .duration_since(UNIX_EPOCH)\n        .unwrap()\n        .subsec_nanos();\n    let rahasia = (nanos % 100 + 1) as i32;\n    let mut tebakan = 0;\n\n    println!("Aku memilih angka 1-100. Tebak ya!");\n\n    loop {\n        let mut masukan = String::new();\n        io::stdin()\n            .read_line(&mut masukan)\n            .expect("Gagal membaca masukan");\n\n        let jawab: i32 = match masukan.trim().parse() {\n            Ok(angka) => angka,\n            Err(_) => {\n                println!("Masukkan angka ya!");\n                continue;\n            }\n        };\n\n        tebakan += 1;\n\n        match jawab.cmp(&rahasia) {\n            Ordering::Less => println!("Terlalu kecil, coba lebih besar."),\n            Ordering::Greater => println!("Terlalu besar, coba lebih kecil."),\n            Ordering::Equal => {\n                println!("Benar! Angkanya {}. Kamu menebak {} kali.", rahasia, tebakan);\n                break;\n            }\n        }\n    }\n}',
      goal: 'Membuat permainan tebak angka versi Rust: program memilih angka rahasia 1–100, kamu menebak lewat terminal dengan petunjuk terlalu besar atau terlalu kecil sampai benar — semua dari pustaka standar, tanpa crate eksternal.',
      explain: [
        'use mengambil alat dari pustaka standar: Ordering untuk membandingkan, io untuk membaca ketikan, SystemTime untuk angka acak sederhana.',
        'Rust tidak punya pengacak bawaan; triknya memakai nanodetik waktu sekarang: nanos % 100 + 1 menghasilkan angka 1–100 yang berbeda tiap program dijalankan. Nanti di proyek besar orang memakai crate rand.',
        'loop mengulang terus sampai break; io::stdin().read_line(&mut masukan) membaca satu baris ketikanmu.',
        'masukan.trim().parse() mengubah teks jadi angka dan hasilnya Result: Ok(angka) bila berhasil, Err(_) bila kamu mengetik bukan angka.',
        'match pada Result menangani dua kemungkinan itu: Err mencetak peringatan lalu continue mengulang tanpa program panik/crash.',
        'jawab.cmp(&rahasia) membandingkan dan menghasilkan Ordering::Less, Greater, atau Equal; match memilih petunjuknya.',
        'Saat Equal, pesan benar dicetak dan break menghentikan loop.',
      ],
      steps: [
        'Di laptop, buat proyek: cargo new tebak_angka lalu masuk foldernya.',
        'Buka src/main.rs, ganti isinya dengan kode di atas, simpan.',
        'Jalankan perintah run di bawah.',
        'Ketik tebakanmu lalu Enter; coba juga mengetik huruf untuk melihat program tidak crash.',
      ],
      runCommand: 'cargo run',
      expected: 'Contoh satu permainan (angka rahasiamu akan berbeda):\nAku memilih angka 1-100. Tebak ya!\n50\nTerlalu kecil, coba lebih besar.\n75\nTerlalu besar, coba lebih kecil.\n63\nBenar! Angkanya 63. Kamu menebak 3 kali.\nMengetik huruf menampilkan "Masukkan angka ya!" dan permainan lanjut.',
      challenge: 'Ubah rentangnya jadi 1–1000 (nanos % 1000 + 1 dan teks pembukanya), lalu tambahkan batas 10 tebakan: bila habis, cetak angka rahasiannya dan berhenti.',
    ),
    CodeExample(
      id: "daftar-belanja",
      step: 4,
      title: "Tangga 4: Daftar Belanja",
      titleEn: "Step 4: Shopping List",
      level: "Menengah+",
      levelEn: "Intermediate+",
      summary: "Vec + for: tambah item, tampilkan bernomor, dan total harga f64 dengan format 2 desimal.",
      summaryEn: "Vec + for: add items, show them numbered, and total f64 prices with 2-decimal formatting.",
      file: "main.rs",
      code: "fn main() {\n    let mut belanja: Vec<(&str, f64)> = Vec::new();\n    belanja.push((\"Kopi\", 15000.0));\n    belanja.push((\"Roti\", 12500.5));\n    belanja.push((\"Susu\", 9800.25));\n\n    let mut total = 0.0;\n    for (nomor, (nama, harga)) in belanja.iter().enumerate() {\n        println!(\"{}. {} - Rp{:.2}\", nomor + 1, nama, harga);\n        total += harga;\n    }\n    println!(\"Total: Rp{:.2}\", total);\n}",
      goal: "Membuat daftar belanja dengan Vec, wadah daftar utama di Rust: item ditambah satu per satu, ditampilkan bernomor, dan totalnya dihitung dengan harga desimal.",
      explain: [
        "let mut belanja: Vec<(&str, f64)> adalah Vec kosong berisi pasangan (nama, harga); mut karena akan ditambah.",
        "belanja.push((\"Kopi\", 15000.0)) menambahkan item ke akhir Vec; harga memakai f64 agar bisa desimal.",
        "for (nomor, (nama, harga)) in belanja.iter().enumerate() berjalan melewati item sambil memberi nomor mulai 0.",
        "nomor + 1 membuat penomoran tampilan mulai dari 1, seperti daftar pada umumnya.",
        "println!(\"{}. {} - Rp{:.2}\", ...) mencetak harga dengan tepat 2 angka di belakang koma.",
        "total += harga menjumlahkan semua harga: 15000.00 + 12500.50 + 9800.25 = 37300.75.",
        ".iter() meminjam isi Vec untuk dibaca, jadi belanja tetap bisa dipakai sesudah perulangan.",
      ],
      steps: [
        "Di laptop, buat proyek: cargo new daftar_belanja lalu masuk foldernya.",
        "Buka src/main.rs, ganti isinya dengan kode di atas, simpan.",
        "Jalankan cargo run dan cocokkan daftar serta totalnya.",
      ],
      runCommand: "cargo run",
      expected: "1. Kopi - Rp15000.00\n2. Roti - Rp12500.50\n3. Susu - Rp9800.25\nTotal: Rp37300.75",
      challenge: "Tambahkan item \"Teh\" Rp8000.0 dan cetak juga jumlah item dengan belanja.len().",
    ),
    CodeExample(
      id: "struct-produk",
      step: 5,
      title: "Tangga 5: Struct Produk",
      titleEn: "Step 5: Product Struct",
      level: "Lanjutan",
      levelEn: "Advanced",
      summary: "Struct + impl: produk dengan nama, harga, stok, dan method beli() yang menolak bila stok habis.",
      summaryEn: "Struct + impl: a product with name, price, stock, and a beli() method that refuses when stock runs out.",
      file: "main.rs",
      code: "struct Produk {\n    nama: String,\n    harga: f64,\n    stok: i32,\n}\n\nimpl Produk {\n    fn beli(&mut self, jumlah: i32) {\n        if jumlah > self.stok {\n            println!(\"{} habis/tidak cukup (stok {}).\", self.nama, self.stok);\n            return;\n        }\n        self.stok -= jumlah;\n        println!(\n            \"Terjual {} {} seharga Rp{:.2}. Sisa stok {}.\",\n            jumlah,\n            self.nama,\n            self.harga * jumlah as f64,\n            self.stok\n        );\n    }\n}\n\nfn main() {\n    let mut kopi = Produk {\n        nama: String::from(\"Kopi\"),\n        harga: 15000.0,\n        stok: 5,\n    };\n    kopi.beli(2);\n    kopi.beli(4);\n    kopi.beli(3);\n}",
      goal: "Membuat tipe data sendiri dengan struct: Produk menyimpan nama, harga, dan stok, dan method beli() menjaga stok tidak pernah minus.",
      explain: [
        "struct Produk mendefinisikan cetakan data dengan tiga field: nama String, harga f64, stok i32.",
        "impl Produk adalah tempat method tinggal; beli(&mut self, jumlah) boleh mengubah produk karena &mut self.",
        "Pemeriksaan if jumlah > self.stok menolak pembelian melebihi stok dan return lebih awal.",
        "self.stok -= jumlah mengurangi stok; harga * jumlah as f64 mengubah jumlah bulat jadi desimal agar bisa dikali harga.",
        "String::from(\"Kopi\") membuat teks milik sendiri yang bisa disimpan di struct.",
        "let mut kopi wajib mut karena method beli mengubah stoknya.",
        "Urutan uji di main: beli 2 berhasil (stok 3), beli 4 ditolak, beli 3 berhasil (stok 0).",
      ],
      steps: [
        "Di laptop, buat proyek: cargo new struct_produk lalu masuk foldernya.",
        "Buka src/main.rs, ganti isinya dengan kode di atas, simpan.",
        "Jalankan cargo run dan perhatikan pembelian yang ditolak.",
      ],
      runCommand: "cargo run",
      expected: "Terjual 2 Kopi seharga Rp30000.00. Sisa stok 3.\nKopi habis/tidak cukup (stok 3).\nTerjual 3 Kopi seharga Rp45000.00. Sisa stok 0.",
      challenge: "Tambahkan method tambah_stok(&mut self, jumlah) dan panggil sesudah stok habis, lalu beli lagi 1.",
    ),
    CodeExample(
      id: "pengelola-inventaris",
      step: 6,
      title: "Proyek Mini: Pengelola Inventaris",
      titleEn: "Mini Project: Inventory Manager",
      level: "Proyek Mini",
      levelEn: "Mini Project",
      summary: "Proyek mini Rust: Vec<Produk> — tambah produk, jual, dan laporan stok menipis.",
      summaryEn: "Rust mini project: Vec<Produk> — add products, sell them, and report low stock.",
      file: "main.rs",
      code: "struct Produk {\n    nama: String,\n    harga: f64,\n    stok: i32,\n}\n\nimpl Produk {\n    fn jual(&mut self, jumlah: i32) {\n        if jumlah <= self.stok {\n            self.stok -= jumlah;\n            println!(\"Terjual {} {} (Rp{:.2}).\", jumlah, self.nama, self.harga * jumlah as f64);\n        } else {\n            println!(\"{} tidak cukup (stok {}).\", self.nama, self.stok);\n        }\n    }\n}\n\nfn main() {\n    let mut gudang = vec![\n        Produk { nama: String::from(\"Kopi\"), harga: 15000.0, stok: 5 },\n        Produk { nama: String::from(\"Roti\"), harga: 12000.0, stok: 3 },\n        Produk { nama: String::from(\"Susu\"), harga: 10000.0, stok: 8 },\n    ];\n\n    gudang[0].jual(3);\n    gudang[1].jual(2);\n    gudang[2].jual(1);\n\n    println!(\"\\nLaporan stok:\");\n    for produk in &gudang {\n        let tanda = if produk.stok <= 2 { \" <- stok menipis!\" } else { \"\" };\n        println!(\"{}: stok {}{}\", produk.nama, produk.stok, tanda);\n    }\n}",
      goal: "Proyek mini pertamamu yang utuh di Rust: gudang berisi beberapa produk yang bisa dijual, ditutup laporan stok dengan tanda khusus untuk stok yang menipis.",
      explain: [
        "struct Produk dan impl-nya sama seperti tangga 5 — sekarang dipakai untuk banyak produk sekaligus.",
        "let mut gudang = vec![...] membuat Vec berisi tiga Produk langsung saat dideklarasikan.",
        "gudang[0].jual(3) menjual produk pertama; indeks Vec mulai dari 0 seperti array.",
        "Method jual menolak penjualan melebihi stok, jadi stok tidak pernah minus.",
        "for produk in &gudang membaca tiap produk untuk laporan tanpa mengambil alih Vec-nya.",
        "let tanda = if produk.stok <= 2 { \" <- stok menipis!\" } else { \"\" }; memilih tanda peringatan dengan if sebagai nilai.",
        "Sesudah penjualan: Kopi stok 2 dan Roti stok 1 bertanda menipis, Susu stok 7 aman.",
      ],
      steps: [
        "Di laptop, buat proyek: cargo new pengelola_inventaris lalu masuk foldernya.",
        "Buka src/main.rs, ganti isinya dengan kode di atas, simpan.",
        "Jalankan cargo run dan cocokkan laporan stoknya.",
      ],
      runCommand: "cargo run",
      expected: "Terjual 3 Kopi (Rp45000.00).\nTerjual 2 Roti (Rp24000.00).\nTerjual 1 Susu (Rp10000.00).\n\nLaporan stok:\nKopi: stok 2 <- stok menipis!\nRoti: stok 1 <- stok menipis!\nSusu: stok 7",
      challenge: "Tambahkan produk \"Teh\" stok 10, jual 9, dan hitung total nilai gudang (harga × stok semua produk) di akhir laporan.",
    ),
  ],
  // Blood (pre-alpha): contoh mengikuti pola dokumentasi/contoh terverifikasi
  // resmi per 2 Jan 2027 — bukan hasil menjalankan compiler di sini.
  'blood': [
    CodeExample(
      id: 'hello',
      title: 'Proyek Pertama: Hello World',
      level: 'Pemula',
      summary: 'Program Blood pertamamu: namespace, greet, dan main yang menyatakan needs/fails. Blood masih pre-alpha!',
      summaryEn: 'Your first Blood program: namespace, greet, and a main that declares needs/fails. Blood is still pre-alpha!',
      file: 'main.blood',
      code: 'namespace hello\n\npub fn greet() -> str {\n    "Hello, World!"\n}\n\npub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {\n    std.sys.Stdio.write_out(greet())?\n}',
      goal: 'Program pertamamu di Blood, mengikuti pola proyek resmi blood new: fungsi greet mengembalikan teks, main mencetaknya lewat layanan Stdio. Ingat: Blood masih early pre-alpha, sintaks bisa berubah.',
      explain: [
        'namespace hello memberi nama ruang file ini, seperti contoh resmi.',
        'pub fn greet() -> str: fungsi publik yang mengembalikan teks; ekspresi terakhir adalah nilai baliknya.',
        'needs { std.sys.Stdio } menyatakan main memakai layanan terminal — ciri khas effects Blood.',
        'fails { std.sys.IoError } menyatakan main bisa gagal karena error I/O.',
        'std.sys.Stdio.write_out(greet())? mencetak hasil greet; tanda ? meneruskan error bila gagal.',
      ],
      steps: [
        'Di laptop: blood new hello lalu cd hello (install hanya dari README resmi, baca script-nya dulu).',
        'Buka main.blood, samakan isinya dengan kode di atas, simpan.',
        'Jalankan blood check, lalu blood test, lalu blood run.',
      ],
      runCommand: 'blood check && blood test && blood run',
      expected: 'Hello, World!',
      challenge: 'Ubah teks greet jadi "Hello, Danryu!", jalankan blood check dan blood run lagi. Sesudah update Blood, cek blood guide — sintaks pre-alpha bisa berubah.',
    ),
    CodeExample(
      id: 'sapa-hitung',
      step: 2,
      title: 'Tangga 2: Sapa & Hitung',
      titleEn: 'Step 2: Greet & Calculate',
      level: 'Pemula+',
      levelEn: 'Beginner+',
      summary: 'Fungsi + let bertipe: hitung total bayar dan buktikan dengan test assert.',
      summaryEn: 'Functions + typed let: calculate a total and prove it with an assert test.',
      file: 'main.blood',
      code: 'namespace sapa_hitung\n\nfn total_bayar(harga: u64, jumlah: u64) -> u64 {\n    let diskon: u64 = 0\n    harga * jumlah - diskon\n}\n\npub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {\n    std.sys.Stdio.write_out("Struk Blood siap!\\n")?\n}\n\ntest "total bayar" {\n    assert total_bayar(15000, 2) == 30000\n    assert total_bayar(12000, 1) == 12000\n}',
      goal: 'Membuat fungsi hitung pertama di Blood: parameter bertipe u64, let bertipe eksplisit, dan test assert yang membuktikan hasilnya — gaya verifikasi khas Blood.',
      explain: [
        'fn total_bayar(harga: u64, jumlah: u64) -> u64 menerima dua bilangan dan mengembalikan bilangan.',
        'let diskon: u64 = 0 mengikat nama diskon dengan tipe u64, pola dari contoh resmi let pos: u64 = 0.',
        'Ekspresi terakhir harga * jumlah - diskon adalah nilai balik: 15000 * 2 - 0 = 30000.',
        'main tetap menyatakan needs/fails dan mencetak lewat Stdio seperti tangga 1.',
        'test + assert memeriksa dua kasus sekaligus; blood test menjalankannya.',
      ],
      steps: [
        'Di laptop: blood new sapa_hitung lalu cd sapa_hitung.',
        'Ganti isi main.blood dengan kode di atas, simpan.',
        'Jalankan blood check, blood test (harus lulus), lalu blood run.',
      ],
      runCommand: 'blood check && blood test && blood run',
      expected: 'blood test: test "total bayar" lulus\nblood run mencetak: Struk Blood siap!',
      challenge: 'Ubah diskon jadi 2000, hitung dulu total_bayar(15000, 2) yang baru, perbarui assert-nya, lalu blood test.',
    ),
    CodeExample(
      id: 'nilai-kuartal',
      step: 3,
      title: 'Tangga 3: Nilai & Kuartal',
      titleEn: 'Step 3: Grades & Quarters',
      level: 'Menengah',
      levelEn: 'Intermediate',
      summary: 'if sebagai nilai + match pola gabungan: status lulus dan kuartal bulan.',
      summaryEn: 'if as a value + grouped match patterns: pass status and month quarters.',
      file: 'main.blood',
      code: 'namespace nilai_kuartal\n\nfn status(nilai: u64) -> str {\n    if nilai >= 75 { "Lulus" } else { "Remedial" }\n}\n\nfn quarter(m: u8) -> str {\n    match m {\n        1 | 2 | 3 => "Q1"\n        4 | 5 | 6 => "Q2"\n        7 | 8 | 9 => "Q3"\n        10 | 11 | 12 => "Q4"\n        _ => "Bulan tidak valid"\n    }\n}\n\npub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {\n    std.sys.Stdio.write_out("Nilai dan kuartal siap dicek!\\n")?\n}\n\ntest "status dan kuartal" {\n    assert status(80) == "Lulus"\n    assert status(60) == "Remedial"\n    assert quarter(11) == "Q4"\n    assert quarter(13) == "Bulan tidak valid"\n}',
      goal: 'Dua cara memilih di Blood: if yang menghasilkan nilai untuk status nilai, dan match berpola gabungan untuk kuartal — pola quarter ini persis contoh terverifikasi resmi.',
      explain: [
        'if nilai >= 75 { "Lulus" } else { "Remedial" } adalah ekspresi: hasilnya langsung nilai balik fungsi.',
        'match m membandingkan bulan ke pola; 1 | 2 | 3 berarti salah satu dari ketiganya.',
        'Cabang _ menangkap nilai di luar 1-12, misalnya 13.',
        'quarter(11) masuk pola 10 | 11 | 12 sehingga hasilnya "Q4".',
        'Empat assert membuktikan kedua fungsi, termasuk kasus tidak valid.',
      ],
      steps: [
        'Di laptop: blood new nilai_kuartal lalu cd nilai_kuartal.',
        'Ganti isi main.blood dengan kode di atas, simpan.',
        'Jalankan blood check, blood test, lalu blood run.',
      ],
      runCommand: 'blood check && blood test && blood run',
      expected: 'blood test: test "status dan kuartal" lulus\nblood run mencetak: Nilai dan kuartal siap dicek!',
      challenge: 'Tambahkan fn huruf(nilai: u64) -> str dengan if berantai A/B/C, plus assert untuk tiap huruf.',
    ),
    CodeExample(
      id: 'tabel-jumlah',
      step: 4,
      title: 'Tangga 4: Tabel Jumlah',
      titleEn: 'Step 4: Sum Table',
      level: 'Menengah+',
      levelEn: 'Intermediate+',
      summary: 'for + range: jumlahkan 1 sampai 10 dan buktikan hasilnya 55.',
      summaryEn: 'for + range: sum 1 to 10 and prove the result is 55.',
      file: 'main.blood',
      code: 'namespace tabel_jumlah\n\nfn jumlah_sampai(n: u64) -> u64 {\n    let total: u64 = 0\n    for i in 1..11u64 {\n        total += i\n    }\n    total\n}\n\npub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {\n    std.sys.Stdio.write_out("Tabel jumlah siap!\\n")?\n}\n\ntest "jumlah 1 sampai 10" {\n    assert jumlah_sampai(10) == 55\n}',
      goal: 'Perulangan pertama di Blood: for berjalan melewati range 1..11u64 sambil menjumlahkan, pola range yang sama dengan contoh resmi for i in 0..4u64.',
      explain: [
        'for i in 1..11u64 berarti i = 1, 2, ..., 10; ujung 11 tidak termasuk.',
        'let total: u64 = 0 adalah penampung awal.',
        'total += i menambahkan i tiap putaran, pola yang sama dengan contoh resmi pencarian byte.',
        'Sesudah loop, total bernilai 55 dan menjadi nilai balik.',
        'Parameter n belum dipakai membatasi range di versi ini — itu bahan tantanganmu.',
      ],
      steps: [
        'Di laptop: blood new tabel_jumlah lalu cd tabel_jumlah.',
        'Ganti isi main.blood dengan kode di atas, simpan.',
        'Jalankan blood check, blood test, lalu blood run.',
      ],
      runCommand: 'blood check && blood test && blood run',
      expected: 'blood test: test "jumlah 1 sampai 10" lulus\nblood run mencetak: Tabel jumlah siap!',
      challenge: 'Ubah range jadi 1..101u64, tebak jumlah 1 sampai 100, lalu buktikan dengan assert. Cek blood guide bila ingin range mengikuti parameter n.',
    ),
    CodeExample(
      id: 'struct-produk',
      step: 5,
      title: 'Tangga 5: Struct Produk',
      titleEn: 'Step 5: Product Struct',
      level: 'Lanjutan',
      levelEn: 'Advanced',
      summary: 'Struct + @derive(std.Json): data produk rapi, kode JSON dibuatkan compiler.',
      summaryEn: 'Struct + @derive(std.Json): tidy product data, JSON code generated by the compiler.',
      file: 'main.blood',
      code: 'namespace struct_produk\n\n@derive(std.Json, Eq, Show)\nstruct Produk {\n    nama: str,\n    harga: i64,\n    stok: i64,\n}\n\nfn nilai_stok(p: Produk) -> i64 {\n    p.harga * p.stok\n}\n\npub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {\n    std.sys.Stdio.write_out("Struct produk siap!\\n")?\n}\n\ntest "produk kopi" {\n    let kopi = Produk { nama: "Kopi", harga: 15000, stok: 5 }\n    assert kopi.nama == "Kopi"\n    assert nilai_stok(kopi) == 75000\n}',
      goal: 'Mengelompokkan data produk dalam struct dan meminta compiler membuatkan dukungan JSON lewat @derive — pola persis contoh resmi @derive(std.Json, Eq, Show) struct User.',
      explain: [
        '@derive(std.Json, Eq, Show) menyuruh compiler membuatkan kode JSON, perbandingan, dan tampilan untuk Produk.',
        'struct Produk punya tiga field: nama str, harga i64, stok i64.',
        'Produk { nama: "Kopi", harga: 15000, stok: 5 } membuat nilainya, seperti User { id, name: "Ada" } di contoh resmi.',
        'p.harga dan p.stok membaca field dengan titik; nilai_stok mengalikannya: 15000 * 5 = 75000.',
        'Cara memanggil hasil derive JSON-nya cek blood guide std — API pre-alpha bisa berubah, jadi tidak dikarang di sini.',
      ],
      steps: [
        'Di laptop: blood new struct_produk lalu cd struct_produk.',
        'Ganti isi main.blood dengan kode di atas, simpan.',
        'Jalankan blood check, blood test, lalu blood run.',
        'Jalankan blood guide std dan cari cara memakai std.Json hasil derive.',
      ],
      runCommand: 'blood check && blood test && blood run',
      expected: 'blood test: test "produk kopi" lulus\nblood run mencetak: Struct produk siap!',
      challenge: 'Tambahkan field kategori: str, buat produk kedua, dan assert nilai stoknya.',
    ),
    CodeExample(
      id: 'pengelola-tugas',
      step: 6,
      title: 'Proyek Mini: Pengelola Tugas',
      titleEn: 'Mini Project: Task Manager',
      level: 'Proyek Mini',
      levelEn: 'Mini Project',
      summary: 'Proyek mini Blood: struct Tugas + perulangan indeks + test — workflow check/test/run ala agent.',
      summaryEn: 'Blood mini project: a Task struct + index loop + tests — the agent-style check/test/run workflow.',
      file: 'main.blood',
      code: 'namespace pengelola_tugas\n\n@derive(std.Json, Eq, Show)\nstruct Tugas {\n    judul: str,\n    selesai: bool,\n}\n\nfn hitung_selesai(daftar: [Tugas]) -> u64 {\n    let total: u64 = 0\n    for i in 0..daftar.len() {\n        if daftar[i].selesai {\n            total += 1\n        }\n    }\n    total\n}\n\npub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {\n    std.sys.Stdio.write_out("Pengelola tugas Blood siap!\\n")?\n}\n\ntest "hitung tugas selesai" {\n    let daftar = [\n        Tugas { judul: "Belajar Blood", selesai: true },\n        Tugas { judul: "Praktik di laptop", selesai: true },\n        Tugas { judul: "Baca blood guide", selesai: false },\n    ]\n    assert daftar.len() == 3\n    assert hitung_selesai(daftar) == 2\n}',
      goal: 'Proyek mini pertamamu di Blood: daftar tugas dalam memori, fungsi menghitung yang selesai dengan perulangan indeks, dan test yang membuktikannya — merasakan workflow blood check/test/run yang dirancang cepat untuk AI agent. Tetap ingat: pre-alpha, bukan untuk produksi.',
      explain: [
        'struct Tugas mengelompokkan judul dan status selesai, lengkap dengan @derive(std.Json, Eq, Show).',
        'daftar: [Tugas] adalah deretan Tugas, pola tipe deretan seperti [u8] di contoh resmi.',
        'for i in 0..daftar.len() berjalan melewati indeks 0, 1, 2; daftar[i].selesai membaca status tiap tugas.',
        'total += 1 hanya jalan untuk tugas yang selesai, jadi hasilnya 2 dari 3 tugas.',
        'Test membuktikan panjang daftar dan hitungan selesai sekaligus.',
        'Semua pola di sini mengikuti dokumentasi/contoh resmi per 2 Jan 2027; bila blood check protes sesudah update, cek blood guide — sintaks pre-alpha memang bisa berubah.',
      ],
      steps: [
        'Di laptop: blood new pengelola_tugas lalu cd pengelola_tugas.',
        'Ganti isi main.blood dengan kode di atas, simpan.',
        'Jalankan blood check, blood test, lalu blood run.',
        'Ubah satu tugas jadi selesai: true dan perbarui assert-nya.',
      ],
      runCommand: 'blood check && blood test && blood run',
      expected: 'blood test: test "hitung tugas selesai" lulus\nblood run mencetak: Pengelola tugas Blood siap!',
      challenge: 'Tambahkan fn hitung_belum(daftar: [Tugas]) -> u64 dan assert hasilnya 1. Lalu baca skills/blood/SKILL.md di repo resmi — panduan yang sama yang dibaca AI agent.',
    ),
  ],
};

List<CodeExample> examplesFor(Track t) => codeExamples[t.id] ?? const [];
CodeExample? helloExample(Track t) {
  final list = examplesFor(t);
  return list.isEmpty ? null : list.first;
}

/// Status selesai contoh disimpan terpisah per contoh
/// (`<exampleId>_<trackId>`, mis. hello_python yang lama tetap dipakai)
/// agar hitungan progres pelajaran lama tidak berubah.
bool exampleDone(Track t, CodeExample e) =>
    Progress.prefs.getBool('${e.id}_${t.id}') ?? false;

Future<void> setExampleDone(Track t, CodeExample e, bool done) =>
    Progress.prefs.setBool('${e.id}_${t.id}', done);

class LearnList extends StatelessWidget {
  final Track track;
  final ValueChanged<int> onOpen;
  final ValueChanged<CodeExample> onOpenExample;
  const LearnList({
    super.key,
    required this.track,
    required this.onOpen,
    required this.onOpenExample,
  });
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final t = track;
    final done = Progress.set('done_${t.id}');
    final frac = t.lessons.isEmpty ? 0.0 : done.length / t.lessons.length;
    final examples = examplesFor(t);
    final exDone = examples.where((e) => exampleDone(t, e)).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        TrackHeader(track: t, onBack: () => Navigator.pop(context)),
        const SizedBox(height: 22),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      gradient: ctaGradient,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tr(
                        'TRACK ${shortName(t).toUpperCase()}',
                        '${shortName(t).toUpperCase()} TRACK',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr('Belajar ${shortName(t)}', 'Learn ${shortName(t)}'),
                    style: ts(context, 25, FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'Tutorial konsep, kode dijelaskan baris demi baris, lalu kuis trace.',
                      'Concept tutorial, code explained line by line, then a trace quiz.',
                    ),
                    style: ts(context, 14, FontWeight.w500, p.sub),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Column(
              children: [
                ProgressRing(fraction: frac, size: 68, color: trackColor(t)),
                const SizedBox(height: 6),
                Text(
                  tr(
                    '${done.length} dari ${t.lessons.length}',
                    '${done.length} of ${t.lessons.length}',
                  ),
                  style: ts(context, 12.5, FontWeight.w600, p.sub),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                tr(
                  'Contoh Coding — Tangga 1–${examples.length}',
                  'Coding Examples — Steps 1–${examples.length}',
                ),
                style: ts(context, 17, FontWeight.w800),
              ),
            ),
            Text(
              tr(
                '$exDone dari ${examples.length} selesai',
                '$exDone of ${examples.length} done',
              ),
              style: ts(context, 12.5, FontWeight.w600, p.sub),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          tr(
            'Contoh proyek bertahap makin rumit, dari Hello World sampai proyek mini. Kerjakan berurutan.',
            'Project examples that grow step by step, from Hello World to a mini project. Do them in order.',
          ),
          style: ts(context, 13, FontWeight.w500, p.sub),
        ),
        const SizedBox(height: 14),
        for (final ex in examples) ...[
          Builder(
            builder: (context) {
              final doneEx = exampleDone(t, ex);
              return SoftCard(
                padding: const EdgeInsets.all(16),
                borderColor: trackColor(t).withValues(alpha: 0.45),
                onTap: () => onOpenExample(ex),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TrackIcon(track: t, size: 52),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: ctaGradient,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      tr(ex.badge, ex.badgeEn),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.chipBg,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      tr(ex.level, ex.levelEn),
                                      style: TextStyle(
                                        color: teal,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (doneEx)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE3F6EC),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.check_circle,
                                            size: 12,
                                            color: Color(0xFF1E9E57),
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            tr('Selesai', 'Done'),
                                            style: const TextStyle(
                                              color: Color(0xFF1E9E57),
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 7),
                              Text(
                                tr(ex.title, ex.titleEn),
                                style: ts(context, 16.5, FontWeight.w800),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                ex.summary.isNotEmpty
                                    ? tr(ex.summary, ex.summaryEn)
                                    : tr(
                                        'Contoh proyek pertamamu di ${shortName(t)} — kode, penjelasan, dan cara menjalankannya di laptop.',
                                        'Your first ${shortName(t)} project example — code, explanation, and how to run it on a laptop.',
                                      ),
                                style: ts(
                                  context,
                                  12.5,
                                  FontWeight.w500,
                                  p.sub,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: trackGradient(t),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Text(
                        tr('Buka Proyek →', 'Open Project →'),
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          color: t.id == 'javascript' ? navy : Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
        ],
        const SizedBox(height: 8),
        Text(
          tr('Pelajaran', 'Lessons'),
          style: ts(context, 17, FontWeight.w800),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < t.lessons.length; i++) ...[
          SoftCard(
            padding: const EdgeInsets.all(14),
            onTap: () => onOpen(i),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: done.contains(t.lessons[i].id)
                        ? const LinearGradient(
                            colors: [Color(0xFF2FBF71), Color(0xFF1E9E57)],
                          )
                        : trackGradient(t),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: done.contains(t.lessons[i].id)
                      ? const Icon(Icons.check, color: Colors.white, size: 24)
                      : Text(
                          '${i + 1}',
                          style: TextStyle(
                            color: t.id == 'javascript' ? navy : Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.lessons[i].title,
                        style: ts(context, 15.5, FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        tr(
                          '${t.lessons[i].minutes} menit · ${shortName(t)}',
                          '${t.lessons[i].minutes} min · ${shortName(t)}',
                        ),
                        style: ts(context, 12.5, FontWeight.w500, p.sub),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: p.sub),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class HelloExamplePage extends StatefulWidget {
  final Track track;
  final CodeExample example;
  final VoidCallback onBack;
  const HelloExamplePage({
    super.key,
    required this.track,
    required this.example,
    required this.onBack,
  });
  @override
  State<HelloExamplePage> createState() => _HelloExamplePageState();
}

class _HelloExamplePageState extends State<HelloExamplePage> {
  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Text(text, style: ts(context, 16.5, FontWeight.w800)),
  );

  Widget _numbered(List<String> items) {
    final p = Pal.of(context);
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.chipBg,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: teal,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    items[i],
                    style: ts(context, 13.5, FontWeight.w500, p.sub),
                  ),
                ),
              ],
            ),
            if (i < items.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final t = widget.track;
    final ex = widget.example;
    final done = exampleDone(t, ex);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        TrackHeader(track: t, onBack: widget.onBack),
        const SizedBox(height: 22),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: const BoxDecoration(
                gradient: ctaGradient,
                borderRadius: BorderRadius.all(Radius.circular(8)),
              ),
              child: Text(
                tr(ex.badge, ex.badgeEn),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: p.chipBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                tr(ex.level, ex.levelEn),
                style: const TextStyle(
                  color: teal,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (done) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F6EC),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 13,
                      color: Color(0xFF1E9E57),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tr('Selesai', 'Done'),
                      style: const TextStyle(
                        color: Color(0xFF1E9E57),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Text(tr(ex.title, ex.titleEn), style: ts(context, 25, FontWeight.w800)),
        const SizedBox(height: 8),
        Text(ex.goal, style: ts(context, 14, FontWeight.w500, p.sub)),
        _sectionTitle(tr('Kode proyek', 'Project code')),
        CodeWindow(code: ex.code, file: ex.file),
        _sectionTitle(tr('Penjelasan baris demi baris', 'Line by line')),
        _numbered(ex.explain),
        _sectionTitle(tr('Praktik di laptop', 'Practice on a laptop')),
        _numbered(ex.steps),
        const SizedBox(height: 12),
        SoftCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Perintah run', 'Run command'),
                style: ts(context, 13.5, FontWeight.w700, p.sub),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A2536),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SelectableText(
                  ex.runCommand,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13.5,
                    color: Color(0xFF7EE2C8),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                tr('Hasil yang diharapkan', 'Expected result'),
                style: ts(context, 13.5, FontWeight.w700, p.sub),
              ),
              const SizedBox(height: 6),
              Text(ex.expected, style: ts(context, 14, FontWeight.w700)),
            ],
          ),
        ),
        _sectionTitle(tr('Tantangan kecil', 'Mini challenge')),
        SoftCard(
          padding: const EdgeInsets.all(16),
          color: p.dark ? const Color(0xFF2E2A12) : const Color(0xFFFFF7DB),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lightbulb_outline_rounded,
                color: Color(0xFFF2A900),
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  ex.challenge,
                  style: ts(context, 13.5, FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        GradientButton(
          label: done
              ? tr('Sudah selesai ✓', 'Completed ✓')
              : tr('Tandai selesai', 'Mark as done'),
          onPressed: () async {
            await setExampleDone(t, ex, !done);
            if (mounted) setState(() {});
          },
        ),
      ],
    );
  }
}

class LessonStep {
  final String label, text, code, tip;
  const LessonStep(this.label, this.text, this.code, this.tip);
}

/// Chip langkah lesson: tap mengganti isi kartu konsep, kode, dan tip.
/// fl5 (Widget Dasar) persis gambar konsep; lesson lain diturunkan dari
/// isi lesson-nya sendiri.
List<LessonStep> lessonSteps(Track t, Lesson l) {
  if (l.id == 'fl5') {
    const base =
        "import 'package:flutter/material.dart';\n\nvoid main() {\n  runApp(const MyApp());\n}\n\nclass MyApp extends StatelessWidget {\n  const MyApp({super.key});\n  @override\n  Widget build(BuildContext context) {\n    return MaterialApp(\n      home: Scaffold(\n        body: Center(\n          child: Container(\n            padding: const EdgeInsets.all(16),\n            color: Colors.cyan,\n            child: const Text('Halo, CodeCraft!'),\n          ),\n        ),\n      ),\n    );\n  }\n}";
    return [
      LessonStep(
        tr('Pengenalan', 'Intro'),
        tr(
          'Widget adalah semua elemen yang kamu lihat di layar. Dengan Container, Text, dan Column, kamu bisa memberi padding, warna, dan ukuran pada widget lain.',
          'Widgets are everything you see on screen. With Container, Text, and Column you can add padding, color, and size to other widgets.',
        ),
        base,
        tr(
          'coba ubah warna dan padding Container, lalu lihat hasilnya di preview!',
          'try changing the Container color and padding, then see the result in preview!',
        ),
      ),
      LessonStep(
        'Container',
        tr(
          'Container adalah kotak serbaguna: atur padding (jarak dalam), margin (jarak luar), color, dan ukuran di satu tempat. Isinya satu widget lewat child.',
          'Container is a versatile box: set padding, margin, color, and size in one place. It holds one widget via child.',
        ),
        "Container(\n  padding: const EdgeInsets.all(16),\n  margin: const EdgeInsets.all(8),\n  color: Colors.cyan,\n  child: const Text('Halo, CodeCraft!'),\n)",
        tr(
          'EdgeInsets.all(16) memberi jarak 16 di semua sisi. Coba only(left: 24) untuk satu sisi saja.',
          'EdgeInsets.all(16) pads all sides by 16. Try only(left: 24) for a single side.',
        ),
      ),
      LessonStep(
        'Text',
        tr(
          'Text menampilkan tulisan. Gaya huruf diatur lewat style: TextStyle(fontSize, fontWeight, color). Tambahkan const bila isinya tetap.',
          'Text shows writing. Style it with TextStyle(fontSize, fontWeight, color). Add const when the content is fixed.',
        ),
        "const Text(\n  'Halo, CodeCraft!',\n  style: TextStyle(\n    fontSize: 20,\n    fontWeight: FontWeight.bold,\n    color: Colors.white,\n  ),\n)",
        tr(
          'teks panjang bisa dipotong rapi dengan maxLines dan overflow: TextOverflow.ellipsis.',
          'long text can be trimmed neatly with maxLines and overflow: TextOverflow.ellipsis.',
        ),
      ),
      LessonStep(
        'Column',
        tr(
          'Column menyusun banyak widget ke bawah lewat children. Atur jarak antar isi dengan SizedBox, dan perataan dengan mainAxisAlignment / crossAxisAlignment.',
          'Column stacks many widgets vertically via children. Space them with SizedBox and align with mainAxisAlignment / crossAxisAlignment.',
        ),
        "Column(\n  mainAxisSize: MainAxisSize.min,\n  children: [\n    const Text('Halo, CodeCraft!'),\n    const SizedBox(height: 12),\n    Container(\n      padding: const EdgeInsets.all(16),\n      color: Colors.cyan,\n      child: const Text('Belajar Flutter'),\n    ),\n  ],\n)",
        tr(
          'Column di dalam Center akan berada di tengah layar; tanpa Center ia mulai dari atas.',
          'A Column inside Center sits mid-screen; without Center it starts at the top.',
        ),
      ),
    ];
  }
  return [
    LessonStep(
      tr('Pengenalan', 'Intro'),
      l.concept,
      l.code,
      tr(
        'ubah satu nilai pada kode di atas, lalu tebak outputnya sebelum menjalankan di laptop.',
        'change one value in the code above, then guess the output before running it on a laptop.',
      ),
    ),
    LessonStep(
      tr('Kode', 'Code'),
      l.explain.isNotEmpty ? l.explain.first : l.concept,
      l.code,
      tr(
        'baca kode dari atas ke bawah, sebutkan hasil tiap baris sebelum lanjut.',
        'read the code top to bottom and say what each line does before moving on.',
      ),
    ),
    LessonStep(
      tr('Penjelasan', 'Explain'),
      l.explain.join(' '),
      l.code,
      l.quizExplain,
    ),
    LessonStep(
      tr('Praktik', 'Practice'),
      '${l.practiceTitle} — ${l.practiceSteps.join(' ')}',
      l.code,
      tr(
        'kerjakan praktiknya di laptop mengikuti langkah di bawah, jangan hanya dibaca.',
        'do the practice on a laptop following the steps below, do not just read it.',
      ),
    ),
  ];
}

class LessonDetail extends StatefulWidget {
  final Track track;
  final int index;
  final VoidCallback onBack;
  final ValueChanged<int> onNext;
  final VoidCallback onDone;
  const LessonDetail({
    super.key,
    required this.track,
    required this.index,
    required this.onBack,
    required this.onNext,
    required this.onDone,
  });
  @override
  State<LessonDetail> createState() => _LessonDetailState();
}

class _LessonDetailState extends State<LessonDetail> {
  int? picked;
  int step = 0;
  final _keys = List.generate(5, (_) => GlobalKey());
  void _goStep(int i) => setState(() => step = i);
  void _scrollQuiz() {
    final ctx = _keys[3].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
        alignment: 0.05,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final t = widget.track;
    final l = t.lessons[widget.index];
    final done = Progress.set('done_${t.id}');
    final frac = done.length / t.lessons.length;
    final bookmarks = Progress.set('bookmarks_${t.id}');
    final saved = bookmarks.contains(l.id);
    final steps = lessonSteps(t, l);
    final active = steps[step.clamp(0, steps.length - 1)];
    final firstSentence = l.concept.split('. ').first;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        TrackHeader(
          track: t,
          onBack: widget.onBack,
          trailing: CircleIconButton(
            icon: saved ? Icons.bookmark : Icons.bookmark_border,
            onTap: () async {
              final b = Progress.set('bookmarks_${t.id}');
              saved ? b.remove(l.id) : b.add(l.id);
              await Progress.saveSet('bookmarks_${t.id}', b);
              if (mounted) setState(() {});
            },
          ),
        ),
        const SizedBox(height: 22),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      gradient: ctaGradient,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tr(
                        'MODUL ${widget.index + 1} • ${shortName(t).toUpperCase()}',
                        'MODULE ${widget.index + 1} • ${shortName(t).toUpperCase()}',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(l.title, style: ts(context, 25, FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(
                    '$firstSentence.',
                    style: ts(context, 14, FontWeight.w500, p.sub),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Column(
              children: [
                ProgressRing(fraction: frac, size: 68),
                const SizedBox(height: 6),
                Text(
                  tr(
                    '${done.length} dari ${t.lessons.length}',
                    '${done.length} of ${t.lessons.length}',
                  ),
                  style: ts(context, 12.5, FontWeight.w600, p.sub),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              Expanded(
                flex: steps[i].label.length + 6,
                child: InkWell(
                  onTap: () => _goStep(i),
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: step == i ? ctaGradient : null,
                      color: step == i ? null : p.card,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: step == i ? Colors.transparent : p.line,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 17,
                          height: 17,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: step == i
                                ? Colors.white.withValues(alpha: 0.3)
                                : p.chipBg,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: step == i ? Colors.white : teal,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            steps[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: step == i ? Colors.white : p.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (i < steps.length - 1) const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 18),
        SoftCard(
          key: _keys[0],
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.chipBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: teal,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Yuk, pahami dulu!', "Let's understand first!"),
                      style: ts(context, 16.5, FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      active.text,
                      style: ts(context, 14, FontWeight.w500, p.sub),
                    ),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: () => _goStep((step + 1) % steps.length),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr(
                              'Baca ${l.minutes} menit',
                              'Read ${l.minutes} min',
                            ),
                            style: const TextStyle(
                              color: teal,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.arrow_forward,
                            size: 16,
                            color: teal,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          key: _keys[1],
          child: CodeWindow(code: active.code, file: fileName(t)),
        ),
        const SizedBox(height: 16),
        SoftCard(
          key: _keys[2],
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Penjelasan baris demi baris', 'Line-by-line explanation'),
                style: ts(context, 16, FontWeight.w800),
              ),
              const SizedBox(height: 12),
              for (final e in l.explain)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.chipBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check, size: 14, color: teal),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          e,
                          style: ts(context, 14, FontWeight.w500, p.sub),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.dark ? const Color(0xFF3A3312) : const Color(0xFFFFF7DB),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: p.dark ? const Color(0xFF6B5E1E) : const Color(0xFFF3E3A1),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lightbulb_rounded,
                color: Color(0xFFF2B705),
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: ts(context, 14, FontWeight.w500, p.sub),
                    children: [
                      TextSpan(
                        text: 'Tip: ',
                        style: ts(context, 14, FontWeight.w800),
                      ),
                      TextSpan(text: active.tip),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Container(
          key: _keys[3],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Kuis Trace', 'Trace Quiz'),
                style: ts(context, 18, FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(l.quizQ, style: ts(context, 15, FontWeight.w600)),
              const SizedBox(height: 14),
              for (var i = 0; i < l.options.length; i++) ...[
                OptionCard(
                  index: i,
                  text: l.options[i],
                  state: picked == null
                      ? OptState.normal
                      : i == l.answer
                      ? OptState.correct
                      : i == picked
                      ? OptState.wrong
                      : OptState.normal,
                  onTap: picked != null
                      ? null
                      : () async {
                          setState(() => picked = i);
                          if (i == l.answer) {
                            final q = Progress.set('quiz_${t.id}')..add(l.id);
                            await Progress.saveSet('quiz_${t.id}', q);
                            final wrong = Progress.set('wrong_${t.id}')
                              ..remove(l.id);
                            await Progress.saveSet('wrong_${t.id}', wrong);
                          } else {
                            final wrong = Progress.set('wrong_${t.id}')
                              ..add(l.id);
                            await Progress.saveSet('wrong_${t.id}', wrong);
                          }
                        },
                ),
                const SizedBox(height: 10),
              ],
              if (picked != null)
                FeedbackBanner(
                  ok: picked == l.answer,
                  text: picked == l.answer
                      ? tr(
                          'Benar! ${l.quizExplain}',
                          'Correct! ${l.quizExplain}',
                        )
                      : tr(
                          'Hampir! ${l.quizExplain}',
                          'Almost! ${l.quizExplain}',
                        ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        SoftCard(
          key: _keys[4],
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.laptop_mac, color: teal, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr(
                        'Praktik di laptop: ${l.practiceTitle}',
                        'Laptop practice: ${l.practiceTitle}',
                      ),
                      style: ts(context, 16, FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < l.practiceSteps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          gradient: ctaGradient,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.practiceSteps[i],
                          style: ts(context, 14, FontWeight.w500, p.sub),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        GradientButton(
          label: tr('Lanjutkan Belajar', 'Continue Learning'),
          onPressed: () async {
            if (picked == null) {
              _scrollQuiz();
              return;
            }
            final d = Progress.set('done_${t.id}')..add(l.id);
            await Progress.saveSet('done_${t.id}', d);
            if (!mounted) return;
            if (widget.index + 1 < t.lessons.length) {
              widget.onNext(widget.index + 1);
            } else {
              widget.onDone();
            }
          },
        ),
      ],
    );
  }
}

class QuizList extends StatelessWidget {
  final Track track;
  final ValueChanged<int> onOpen;
  const QuizList({super.key, required this.track, required this.onOpen});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final t = track;
    final quiz = Progress.set('quiz_${t.id}');
    final wrong = Progress.set('wrong_${t.id}');
    final frac = t.lessons.isEmpty ? 0.0 : quiz.length / t.lessons.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        TrackHeader(track: t, onBack: () => Navigator.pop(context)),
        const SizedBox(height: 22),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Ujian ${shortName(t)}', '${shortName(t)} Exam'),
                    style: ts(context, 25, FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'Kuis trace per pelajaran. Tebak outputnya, periksa jawabanmu.',
                      'Trace quiz per lesson. Guess the output, check your answer.',
                    ),
                    style: ts(context, 14, FontWeight.w500, p.sub),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Column(
              children: [
                ProgressRing(fraction: frac, size: 68),
                const SizedBox(height: 6),
                Text(
                  tr(
                    '${quiz.length} dari ${t.lessons.length}',
                    '${quiz.length} of ${t.lessons.length}',
                  ),
                  style: ts(context, 12.5, FontWeight.w600, p.sub),
                ),
              ],
            ),
          ],
        ),
        if (wrong.isNotEmpty) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.dark ? const Color(0xFF3A2A12) : const Color(0xFFFFF1DB),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: p.dark
                    ? const Color(0xFF6B4E1E)
                    : const Color(0xFFF3D9A1),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.replay_rounded, color: Color(0xFFF57C00)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tr(
                      'Review queue: ${wrong.length} soal pernah salah — ulangi dulu di bawah.',
                      'Review queue: ${wrong.length} missed questions — retry them below.',
                    ),
                    style: ts(context, 14, FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        for (var i = 0; i < t.lessons.length; i++) ...[
          SoftCard(
            padding: const EdgeInsets.all(14),
            onTap: () => onOpen(i),
            borderColor: wrong.contains(t.lessons[i].id)
                ? const Color(0xFFF3C98B)
                : null,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: quiz.contains(t.lessons[i].id)
                        ? const Color(0xFFE6F7EE)
                        : p.chipBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    quiz.contains(t.lessons[i].id)
                        ? Icons.check_circle_rounded
                        : Icons.help_outline_rounded,
                    color: quiz.contains(t.lessons[i].id)
                        ? const Color(0xFF137333)
                        : teal,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.lessons[i].title,
                        style: ts(context, 15.5, FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        t.lessons[i].quizQ,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ts(context, 12.5, FontWeight.w500, p.sub),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: p.sub),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

(String, Color, Color) difficulty(int index) => switch (index ~/ 2) {
  0 => (tr('Mudah', 'Easy'), const Color(0xFFE6F7EE), const Color(0xFF137333)),
  1 => (
    tr('Sedang', 'Medium'),
    const Color(0xFFFFF1DB),
    const Color(0xFFB25E00),
  ),
  _ => (tr('Sulit', 'Hard'), const Color(0xFFFDECEA), const Color(0xFFB3261E)),
};

class BugList extends StatelessWidget {
  final Track track;
  final ValueChanged<int> onOpen;
  const BugList({super.key, required this.track, required this.onOpen});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final t = track;
    final solved = Progress.set('bugs_${t.id}');
    final frac = t.bugs.isEmpty ? 0.0 : solved.length / t.bugs.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        TrackHeader(track: t, onBack: () => Navigator.pop(context)),
        const SizedBox(height: 22),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bug Lab', style: ts(context, 25, FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'Mode Bug Detective ${shortName(t)} — baca kode rusak, temukan penyebabnya.',
                      '${shortName(t)} Bug Detective mode — read broken code, find the cause.',
                    ),
                    style: ts(context, 14, FontWeight.w500, p.sub),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Column(
              children: [
                ProgressRing(fraction: frac, size: 68),
                const SizedBox(height: 6),
                Text(
                  tr(
                    '${solved.length} dari ${t.bugs.length}',
                    '${solved.length} of ${t.bugs.length}',
                  ),
                  style: ts(context, 12.5, FontWeight.w600, p.sub),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < t.bugs.length; i++) ...[
          SoftCard(
            padding: const EdgeInsets.all(14),
            onTap: () => onOpen(i),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: solved.contains(t.bugs[i].id)
                        ? const Color(0xFFE6F7EE)
                        : const Color(0xFFFDECEA),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    solved.contains(t.bugs[i].id)
                        ? Icons.check_rounded
                        : Icons.bug_report,
                    color: solved.contains(t.bugs[i].id)
                        ? const Color(0xFF137333)
                        : const Color(0xFFB3261E),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.bugs[i].title,
                        style: ts(context, 15.5, FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${tr('Misi', 'Mission')} ${i + 1} · ${shortName(t)}',
                        style: ts(context, 12.5, FontWeight.w500, p.sub),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: difficulty(i).$2,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    difficulty(i).$1,
                    style: TextStyle(
                      color: difficulty(i).$3,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, color: p.sub),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class BugDetail extends StatefulWidget {
  final Track track;
  final int index;
  final VoidCallback onBack;
  final ValueChanged<int> onNext;
  const BugDetail({
    super.key,
    required this.track,
    required this.index,
    required this.onBack,
    required this.onNext,
  });
  @override
  State<BugDetail> createState() => _BugDetailState();
}

class _BugDetailState extends State<BugDetail> {
  int? selected;
  bool checked = false;
  bool showHint = false;

  int? _bugLine(BugCase b) {
    final m = RegExp(r'[Bb]aris (\d+)').firstMatch(b.options[b.answer]);
    if (m == null) return null;
    final n = int.parse(m.group(1)!);
    return n <= b.code.split('\n').length ? n : null;
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final t = widget.track;
    final b = t.bugs[widget.index];
    final solved = Progress.set('bugs_${t.id}');
    final frac = t.bugs.isEmpty ? 0.0 : solved.length / t.bugs.length;
    final correct = checked && selected == b.answer;
    final reveal = checked || showHint;
    final (diffLabel, diffBg, diffFg) = difficulty(widget.index);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Row(
          children: [
            CircleIconButton(
              icon: Icons.arrow_back_ios_new,
              onTap: widget.onBack,
            ),
            Expanded(
              child: Column(
                children: [
                  Text('Bug Lab', style: ts(context, 19, FontWeight.w800)),
                  Text(
                    tr('Mode Bug Detective', 'Bug Detective Mode'),
                    style: ts(context, 12.5, FontWeight.w500, p.sub),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department,
                      color: Color(0xFFFF7A1A),
                      size: 22,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${Progress.streak}',
                      style: ts(context, 17, FontWeight.w800),
                    ),
                  ],
                ),
                Text('Streak', style: ts(context, 11, FontWeight.w600, p.sub)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Misi ${widget.index + 1} dari ${t.bugs.length}',
                      'Mission ${widget.index + 1} of ${t.bugs.length}',
                    ),
                    style: ts(context, 13, FontWeight.w600, p.sub),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr('Temukan bug-nya!', 'Find the bug!'),
                    style: ts(context, 21, FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  ThinProgress(fraction: frac, color: teal),
                ],
              ),
            ),
            const SizedBox(width: 16),
            ProgressRing(fraction: frac, size: 64),
          ],
        ),
        const SizedBox(height: 20),
        SoftCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFFFDECEA),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.bug_report,
                  color: Color(0xFFB3261E),
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bug Detective',
                      style: ts(context, 16.5, FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${shortName(t)} • ${b.title}',
                      style: ts(context, 13, FontWeight.w500, p.sub),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: diffBg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  diffLabel,
                  style: TextStyle(
                    color: diffFg,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        CodeWindow(
          code: b.code,
          file: fileName(t),
          highlightLine: reveal ? _bugLine(b) : null,
          showProblemLabel: reveal,
        ),
        const SizedBox(height: 20),
        Text(b.question, style: ts(context, 16.5, FontWeight.w800)),
        const SizedBox(height: 5),
        Text(
          tr(
            'Perhatikan kode di atas dan pilih jawaban yang tepat!',
            'Look at the code above and pick the right answer!',
          ),
          style: ts(context, 13.5, FontWeight.w500, p.sub),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < b.options.length; i++) ...[
          OptionCard(
            index: i,
            text: b.options[i],
            state: !checked
                ? (selected == i ? OptState.selected : OptState.normal)
                : i == b.answer
                ? OptState.correct
                : i == selected
                ? OptState.wrong
                : OptState.normal,
            onTap: correct
                ? null
                : () => setState(() {
                    selected = i;
                    checked = false;
                  }),
          ),
          const SizedBox(height: 10),
        ],
        if (!correct)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.lightbulb_outline, color: teal),
              label: Text(
                tr('Minta petunjuk', 'Ask for a hint'),
                style: const TextStyle(
                  color: teal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => setState(() => showHint = true),
            ),
          ),
        if (showHint && !correct) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.dark ? const Color(0xFF3A3312) : const Color(0xFFFFF7DB),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lightbulb_rounded,
                  color: Color(0xFFF2B705),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tr('Petunjuk: ${b.hint}', 'Hint: ${b.hint}'),
                    style: ts(context, 13.5, FontWeight.w600, p.sub),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (checked) ...[
          FeedbackBanner(
            ok: correct,
            text: correct
                ? tr('Benar! ${b.explain}', 'Correct! ${b.explain}')
                : tr(
                    'Hampir! Coba periksa lagi. ${b.explain}',
                    'Almost! Take another look. ${b.explain}',
                  ),
          ),
          const SizedBox(height: 16),
        ],
        GradientButton(
          label: correct
              ? (widget.index + 1 < t.bugs.length
                    ? tr('Misi Berikutnya', 'Next Mission')
                    : tr('Kembali ke Bug Lab', 'Back to Bug Lab'))
              : tr('Periksa Jawaban', 'Check Answer'),
          onPressed: correct
              ? () => widget.index + 1 < t.bugs.length
                    ? widget.onNext(widget.index + 1)
                    : widget.onBack()
              : selected == null
              ? null
              : () async {
                  setState(() => checked = true);
                  if (selected == b.answer) {
                    final s = Progress.set('bugs_${t.id}')..add(b.id);
                    await Progress.saveSet('bugs_${t.id}', s);
                    if (mounted) setState(() {});
                  }
                },
        ),
      ],
    );
  }
}

class CardsTab extends StatefulWidget {
  final Track track;
  const CardsTab({super.key, required this.track});
  @override
  State<CardsTab> createState() => _CardsTabState();
}

class _CardsTabState extends State<CardsTab> {
  int index = 0;
  bool flipped = false;
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final t = widget.track;
    final known = Progress.set('cards_${t.id}');
    final card = t.cards[index % t.cards.length];
    final frac = t.cards.isEmpty ? 0.0 : known.length / t.cards.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        TrackHeader(track: t, onBack: () => Navigator.pop(context)),
        const SizedBox(height: 22),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Hafalan ${shortName(t)}', '${shortName(t)} Flashcards'),
                    style: ts(context, 25, FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'Flashcard sintaks ${shortName(t)}. Ketuk kartu untuk membalik.',
                      '${shortName(t)} syntax flashcards. Tap a card to flip it.',
                    ),
                    style: ts(context, 14, FontWeight.w500, p.sub),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Column(
              children: [
                ProgressRing(fraction: frac, size: 68, color: trackColor(t)),
                const SizedBox(height: 6),
                Text(
                  tr(
                    '${known.length} dari ${t.cards.length}',
                    '${known.length} of ${t.cards.length}',
                  ),
                  style: ts(context, 12.5, FontWeight.w600, p.sub),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 22),
        InkWell(
          onTap: () => setState(() => flipped = !flipped),
          borderRadius: BorderRadius.circular(24),
          child: Container(
            height: 260,
            padding: const EdgeInsets.all(24),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: flipped
                  ? const LinearGradient(
                      colors: [Color(0xFF0A2536), Color(0xFF0E3A52)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : trackGradient(t),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: trackColor(t).withValues(alpha: 0.35),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  flipped ? Icons.code_rounded : Icons.style_rounded,
                  color: Colors.white.withValues(alpha: 0.85),
                  size: 30,
                ),
                const SizedBox(height: 16),
                SelectableText(
                  flipped ? card.back : card.front,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: t.id == 'javascript' && !flipped
                        ? navy
                        : Colors.white,
                    fontSize: flipped ? 16.5 : 21,
                    fontWeight: FontWeight.w800,
                    fontFamily: flipped ? 'monospace' : null,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  flipped
                      ? tr('Ketuk untuk kembali', 'Tap to flip back')
                      : tr(
                          'Ketuk untuk melihat jawaban',
                          'Tap to see the answer',
                        ),
                  style: TextStyle(
                    color:
                        (t.id == 'javascript' && !flipped ? navy : Colors.white)
                            .withValues(alpha: 0.8),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        ThinProgress(
          fraction: ((index % t.cards.length) + 1) / t.cards.length,
          color: trackColor(t),
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            'Kartu ${(index % t.cards.length) + 1} dari ${t.cards.length}',
            'Card ${(index % t.cards.length) + 1} of ${t.cards.length}',
          ),
          textAlign: TextAlign.center,
          style: ts(context, 13, FontWeight.w600, p.sub),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () async {
                  final k = Progress.set('cards_${t.id}')..remove(card.id);
                  await Progress.saveSet('cards_${t.id}', k);
                  setState(() {
                    index++;
                    flipped = false;
                  });
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.line),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.replay_rounded, color: p.ink, size: 19),
                      const SizedBox(width: 8),
                      Text(
                        tr('Belum hafal', 'Not yet'),
                        style: ts(context, 15.5, FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GradientButton(
                label: tr('Sudah hafal', 'I know it'),
                onPressed: () async {
                  final k = Progress.set('cards_${t.id}')..add(card.id);
                  await Progress.saveSet('cards_${t.id}', k);
                  setState(() {
                    index++;
                    flipped = false;
                  });
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class PracticeTab extends StatelessWidget {
  final Track track;
  const PracticeTab({super.key, required this.track});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final t = track;
    Widget steps(List<String> items) => Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    gradient: ctaGradient,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    items[i],
                    style: ts(context, 14, FontWeight.w500, p.sub),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        TrackHeader(track: t, onBack: () => Navigator.pop(context)),
        const SizedBox(height: 22),
        Text(
          tr(
            'Praktik Laptop ${shortName(t)}',
            '${shortName(t)} Laptop Practice',
          ),
          style: ts(context, 25, FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: p.chipBg,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.laptop_mac, size: 17, color: teal),
                const SizedBox(width: 8),
                Text(
                  tr(
                    'Belajar di HP, praktik di laptop',
                    'Learn on phone, practice on laptop',
                  ),
                  style: const TextStyle(
                    color: teal,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        SoftCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.chipBg,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.download_rounded,
                      color: teal,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t.setupTitle,
                      style: ts(context, 16.5, FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              steps(t.setupSteps),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SoftCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: trackGradient(t),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.rocket_launch_rounded,
                      color: t.id == 'javascript' ? navy : Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t.projectTitle,
                      style: ts(context, 16.5, FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                t.projectGoal,
                style: ts(context, 14, FontWeight.w500, p.sub),
              ),
              const SizedBox(height: 16),
              steps(t.projectSteps),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          tr(
            'Praktik per pelajaran ada di halaman tiap pelajaran pada tab Belajar ${shortName(t)}.',
            'Per-lesson practice is on each lesson page in the Learn ${shortName(t)} tab.',
          ),
          style: ts(context, 13.5, FontWeight.w500, p.sub),
        ),
      ],
    );
  }
}
