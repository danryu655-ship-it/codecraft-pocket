import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'data.dart';

void main() => runApp(const CodeCraftApp());

class Progress {
  static late SharedPreferences prefs;
  static Future<void> init() async =>
      prefs = await SharedPreferences.getInstance();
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

class CodeCraftApp extends StatelessWidget {
  const CodeCraftApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodeCraft Pocket',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF00ACC1),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFF00ACC1),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const BootPage(),
    );
  }
}

class BootPage extends StatefulWidget {
  const BootPage({super.key});
  @override
  State<BootPage> createState() => _BootPageState();
}

class _BootPageState extends State<BootPage> {
  bool ready = false;
  @override
  void initState() {
    super.initState();
    Progress.init().then((_) async {
      await Progress.touchStreak();
      if (mounted) setState(() => ready = true);
    });
  }

  @override
  Widget build(BuildContext context) => ready
      ? const TrackPicker()
      : const Scaffold(body: Center(child: CircularProgressIndicator()));
}

double trackFraction(Track t) {
  final done = Progress.set('done_${t.id}').length;
  final quiz = Progress.set('quiz_${t.id}').length;
  final bugs = Progress.set('bugs_${t.id}').length;
  final total = t.lessons.length * 2 + t.bugs.length;
  return total == 0 ? 0 : (done + quiz + bugs) / total;
}

class TrackPicker extends StatefulWidget {
  const TrackPicker({super.key});
  @override
  State<TrackPicker> createState() => _TrackPickerState();
}

class _TrackPickerState extends State<TrackPicker> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CodeCraft Pocket')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Belajar di HP, praktik di laptop',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Mau belajar apa hari ini? Belajar di HP, praktik di laptop. Pilih satu bahasa — di dalam track semua tab hanya berisi bahasa itu, tidak tercampur.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.local_fire_department,
                color: Colors.orange,
              ),
              title: Text('Streak belajar: ${Progress.streak} hari'),
              subtitle: const Text(
                'Buka dan belajar tiap hari untuk menjaga streak.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Pilih Track Belajar',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final t in tracks)
            Card(
              child: InkWell(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => TrackShell(track: t)),
                  );
                  if (mounted) setState(() {});
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: Color(t.colorValue),
                        child: Text(
                          t.glyph,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.name,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(t.tagline),
                            const SizedBox(height: 6),
                            Text(
                              '${t.lessons.length} pelajaran · ${t.bugs.length} Bug Lab · ${t.cards.length} flashcard',
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(value: trackFraction(t)),
                            const SizedBox(height: 4),
                            Text(
                              '${(trackFraction(t) * 100).round()}% selesai',
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          const Text(
            'v0.1.0 — offline-first, tanpa login. Progres tersimpan di HP ini per bahasa.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class TrackShell extends StatefulWidget {
  final Track track;
  const TrackShell({super.key, required this.track});
  @override
  State<TrackShell> createState() => _TrackShellState();
}

class _TrackShellState extends State<TrackShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final t = widget.track;
    final pages = [
      LearnTab(track: t),
      QuizTab(track: t),
      BugTab(track: t),
      CardsTab(track: t),
      PracticeTab(track: t),
    ];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(t.colorValue),
        foregroundColor: Colors.white,
        title: Text('Track ${t.name}'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.swap_horiz, color: Colors.white),
            label: const Text(
              'Ganti bahasa',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'Belajar'),
          NavigationDestination(icon: Icon(Icons.quiz), label: 'Kuis'),
          NavigationDestination(icon: Icon(Icons.bug_report), label: 'Bug Lab'),
          NavigationDestination(icon: Icon(Icons.style), label: 'Hafalan'),
          NavigationDestination(icon: Icon(Icons.laptop), label: 'Praktik'),
        ],
      ),
    );
  }
}

class CodeBox extends StatelessWidget {
  final String code;
  const CodeBox(this.code, {super.key});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E1E2E) : const Color(0xFF263238),
        borderRadius: BorderRadius.circular(8),
      ),
      child: SelectableText(
        code,
        style: const TextStyle(
          fontFamily: 'monospace',
          color: Color(0xFFECEFF1),
          fontSize: 13.5,
          height: 1.45,
        ),
      ),
    );
  }
}

class LearnTab extends StatefulWidget {
  final Track track;
  const LearnTab({super.key, required this.track});
  @override
  State<LearnTab> createState() => _LearnTabState();
}

class _LearnTabState extends State<LearnTab> {
  @override
  Widget build(BuildContext context) {
    final t = widget.track;
    final done = Progress.set('done_${t.id}');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Belajar ${t.name}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          '${done.length} dari ${t.lessons.length} pelajaran selesai. Tiap pelajaran: tutorial konsep, contoh kode dijelaskan, lalu kuis trace.',
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < t.lessons.length; i++)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: done.contains(t.lessons[i].id)
                    ? Colors.green
                    : Color(t.colorValue),
                child: Icon(
                  done.contains(t.lessons[i].id)
                      ? Icons.check
                      : Icons.play_arrow,
                  color: Colors.white,
                ),
              ),
              title: Text('${i + 1}. ${t.lessons[i].title}'),
              subtitle: Text('${t.lessons[i].minutes} menit · ${t.name}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LessonPage(track: t, lesson: t.lessons[i]),
                  ),
                );
                if (mounted) setState(() {});
              },
            ),
          ),
      ],
    );
  }
}

class LessonPage extends StatefulWidget {
  final Track track;
  final Lesson lesson;
  const LessonPage({super.key, required this.track, required this.lesson});
  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  int? picked;
  @override
  Widget build(BuildContext context) {
    final t = widget.track, l = widget.lesson;
    return Scaffold(
      appBar: AppBar(title: Text('${t.name} · ${l.title}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Tutorial konsep',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(l.concept),
          const SizedBox(height: 16),
          CodeBox(l.code),
          const SizedBox(height: 12),
          Text(
            'Penjelasan baris demi baris',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final e in l.explain)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(child: Text(e)),
                ],
              ),
            ),
          const Divider(height: 32),
          Text('Kuis trace', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(l.quizQ),
          const SizedBox(height: 8),
          for (var i = 0; i < l.options.length; i++)
            Card(
              color: picked == null
                  ? null
                  : i == l.answer
                  ? Colors.green.withValues(alpha: 0.18)
                  : i == picked
                  ? Colors.red.withValues(alpha: 0.18)
                  : null,
              child: ListTile(
                title: Text(l.options[i]),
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
            ),
          if (picked != null) ...[
            const SizedBox(height: 8),
            Text(
              picked == l.answer
                  ? 'Benar. ${l.quizExplain}'
                  : 'Belum tepat. ${l.quizExplain}',
            ),
          ],
          const Divider(height: 32),
          Text(
            'Praktik di laptop: ${l.practiceTitle}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (var i = 0; i < l.practiceSteps.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${i + 1}.  '),
                  Expanded(child: Text(l.practiceSteps[i])),
                ],
              ),
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: const Text('Tandai pelajaran selesai'),
            onPressed: () async {
              final done = Progress.set('done_${t.id}')..add(l.id);
              await Progress.saveSet('done_${t.id}', done);
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}

class QuizTab extends StatefulWidget {
  final Track track;
  const QuizTab({super.key, required this.track});
  @override
  State<QuizTab> createState() => _QuizTabState();
}

class _QuizTabState extends State<QuizTab> {
  @override
  Widget build(BuildContext context) {
    final t = widget.track;
    final quiz = Progress.set('quiz_${t.id}');
    final wrong = Progress.set('wrong_${t.id}');
    final review = t.lessons.where((l) => wrong.contains(l.id)).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Ujian / Kuis ${t.name}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          'Kuis trace per pelajaran. Benar: ${quiz.length} dari ${t.lessons.length}.',
        ),
        if (review.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Review queue — yang pernah salah, ulangi dulu:',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final l in review)
            Card(
              color: Colors.orange.withValues(alpha: 0.15),
              child: ListTile(
                leading: const Icon(Icons.replay),
                title: Text(l.title),
                subtitle: Text(l.quizQ),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LessonPage(track: t, lesson: l),
                    ),
                  );
                  if (mounted) setState(() {});
                },
              ),
            ),
        ],
        const SizedBox(height: 16),
        for (final l in t.lessons)
          Card(
            child: ListTile(
              leading: Icon(
                quiz.contains(l.id) ? Icons.check_circle : Icons.help_outline,
                color: quiz.contains(l.id) ? Colors.green : null,
              ),
              title: Text(l.title),
              subtitle: Text(l.quizQ),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LessonPage(track: t, lesson: l),
                  ),
                );
                if (mounted) setState(() {});
              },
            ),
          ),
      ],
    );
  }
}

class BugTab extends StatefulWidget {
  final Track track;
  const BugTab({super.key, required this.track});
  @override
  State<BugTab> createState() => _BugTabState();
}

class _BugTabState extends State<BugTab> {
  @override
  Widget build(BuildContext context) {
    final t = widget.track;
    final solved = Progress.set('bugs_${t.id}');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Bug Lab ${t.name}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          'Baca kode rusak, temukan penyebabnya. Terpecahkan: ${solved.length} dari ${t.bugs.length}.',
        ),
        const SizedBox(height: 12),
        for (final b in t.bugs)
          Card(
            child: ListTile(
              leading: Icon(
                solved.contains(b.id) ? Icons.check_circle : Icons.bug_report,
                color: solved.contains(b.id) ? Colors.green : Colors.red,
              ),
              title: Text(b.title),
              subtitle: Text(b.question),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BugPage(track: t, bug: b),
                  ),
                );
                if (mounted) setState(() {});
              },
            ),
          ),
      ],
    );
  }
}

class BugPage extends StatefulWidget {
  final Track track;
  final BugCase bug;
  const BugPage({super.key, required this.track, required this.bug});
  @override
  State<BugPage> createState() => _BugPageState();
}

class _BugPageState extends State<BugPage> {
  int? picked;
  bool showHint = false;
  @override
  Widget build(BuildContext context) {
    final t = widget.track, b = widget.bug;
    return Scaffold(
      appBar: AppBar(title: Text('Bug Lab ${t.name}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(b.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          CodeBox(b.code),
          const SizedBox(height: 16),
          Text(b.question, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (var i = 0; i < b.options.length; i++)
            Card(
              color: picked == null
                  ? null
                  : i == b.answer
                  ? Colors.green.withValues(alpha: 0.18)
                  : i == picked
                  ? Colors.red.withValues(alpha: 0.18)
                  : null,
              child: ListTile(
                leading: CircleAvatar(
                  radius: 14,
                  child: Text('ABCD'[i], style: const TextStyle(fontSize: 12)),
                ),
                title: Text(b.options[i]),
                onTap: picked != null
                    ? null
                    : () async {
                        setState(() => picked = i);
                        if (i == b.answer) {
                          final s = Progress.set('bugs_${t.id}')..add(b.id);
                          await Progress.saveSet('bugs_${t.id}', s);
                        }
                      },
              ),
            ),
          if (picked == null)
            TextButton.icon(
              icon: const Icon(Icons.lightbulb_outline),
              label: const Text('Minta petunjuk'),
              onPressed: () => setState(() => showHint = true),
            ),
          if (showHint && picked == null) Text('Petunjuk: ${b.hint}'),
          if (picked != null) ...[
            const SizedBox(height: 8),
            Text(
              picked == b.answer
                  ? 'Benar. ${b.explain}'
                  : 'Belum tepat. ${b.explain}',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kembali ke Bug Lab'),
            ),
          ],
        ],
      ),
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
    final t = widget.track;
    final known = Progress.set('cards_${t.id}');
    final card = t.cards[index % t.cards.length];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Hafalan ${t.name}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          'Flashcard sintaks ${t.name}. Ketuk kartu untuk membalik. Sudah hafal: ${known.length} dari ${t.cards.length}.',
        ),
        const SizedBox(height: 16),
        InkWell(
          onTap: () => setState(() => flipped = !flipped),
          child: Card(
            color: Color(t.colorValue).withValues(alpha: 0.12),
            child: Container(
              height: 240,
              padding: const EdgeInsets.all(20),
              alignment: Alignment.center,
              child: flipped
                  ? SelectableText(
                      card.back,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 16,
                        height: 1.5,
                      ),
                    )
                  : Text(
                      card.front,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Kartu ${(index % t.cards.length) + 1} dari ${t.cards.length}',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.replay),
                label: const Text('Belum hafal'),
                onPressed: () async {
                  final k = Progress.set('cards_${t.id}')..remove(card.id);
                  await Progress.saveSet('cards_${t.id}', k);
                  setState(() {
                    index++;
                    flipped = false;
                  });
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.check),
                label: const Text('Sudah hafal'),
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
    final t = track;
    Widget steps(List<String> items) => Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 13,
                  child: Text('${i + 1}', style: const TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(items[i])),
              ],
            ),
          ),
      ],
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Praktik Laptop ${t.name}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const Text(
          'Di HP kamu belajar konsepnya; praktik menulis dan menjalankan kode dilakukan di laptop, mengikuti tutorial ini.',
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.setupTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                steps(t.setupSteps),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.projectTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(t.projectGoal),
                steps(t.projectSteps),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Praktik per pelajaran ada di halaman tiap pelajaran pada tab Belajar ${t.name}.',
        ),
      ],
    );
  }
}
