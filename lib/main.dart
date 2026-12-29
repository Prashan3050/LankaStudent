import 'dart:typed_data';
import 'device.dart' if (dart.library.js_interop) 'browser.dart' as pdf;
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'questions.dart';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'catalog.dart';
part 'library.dart';
part 'profile.dart';
part 'reader.dart';

const purple = Color(0xff5942ce),
    ink = Color(0xff201c3a),
    mint = Color(0xffc5f5dc);
const subjects = ['Maths', 'Science', 'English', 'ICT', 'Geography', 'History'];
const icons = [
  Icons.calculate_outlined,
  Icons.science_outlined,
  Icons.auto_stories_outlined,
  Icons.computer,
  Icons.public,
  Icons.account_balance,
];
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await SharedPreferences.getInstance();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LankaStudent',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: purple),
        scaffoldBackgroundColor: const Color(0xfff5f5fc),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: purple,
            minimumSize: const Size(0, 54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
            ),
          ),
        ),
      ),
      home: Study(db),
    ),
  );
}

Widget label(String s, [double size = 16, Color c = ink]) => Text(
      s,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: size,
        color: c,
        height: 1.24,
      ),
    );
Widget gap([double h = 16]) => SizedBox(height: h);
Widget box(List<Widget> kids, [Color color = Colors.white]) => Material(
    color: color,
    borderRadius: BorderRadius.circular(24),
    child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: kids)));
Widget action(String s, VoidCallback f) => FilledButton(
      onPressed: f,
      child: Text(
        s,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
    );
Widget buddy() => Semantics(
      label: 'Kavi the elephant',
      child: SizedBox(
        width: 98,
        height: 94,
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (final x in [-1.0, 1.0])
              Align(
                alignment: Alignment(x, 0),
                child: Container(
                  width: 39,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xffecbada),
                    borderRadius: BorderRadius.circular(26),
                    border:
                        Border.all(color: const Color(0xffac9eee), width: 6),
                  ),
                ),
              ),
            Container(
              width: 68,
              height: 66,
              decoration: BoxDecoration(
                color: const Color(0xffdad6ff),
                borderRadius: BorderRadius.circular(32),
              ),
            ),
            for (final x in [-0.37, 0.37])
              Align(
                alignment: Alignment(x, 0.1),
                child: const CircleAvatar(radius: 4, backgroundColor: ink),
              ),
            Positioned(
              bottom: 0,
              child: Container(
                width: 20,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xffbcb1ff),
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const Positioned(
              top: 0,
              child: Icon(Icons.school_rounded, size: 40, color: ink),
            ),
          ],
        ),
      ),
    );

class Study extends StatefulWidget {
  final SharedPreferences db;
  const Study(this.db, {super.key});
  @override
  State<Study> createState() => _Study();
}

class _Study extends State<Study> {
  SharedPreferences get db => widget.db;
  final name = TextEditingController();
  int? quizGrade;
  int get grade => quizGrade ?? db.getInt('grade') ?? 10;
  int gained = 0;
  bool get underline => db.getBool('underline') ?? false;
  bool mastered(int id) => db.getBool('mastered$id') ?? state(id) == 1;
  int tab = 0, at = 0, selected = -1, points = 0;
  List<int> ids = [], choices = [];
  String title = '';
  String get day => DateTime.now().toIso8601String().split('T').first;
  List<int> get all => List.generate(bank.length, (i) => i);
  int state(int i) => db.getInt('q$i') ?? 0;
  List<int> get missed => all.where((i) => state(i) == -1).toList();
  List<int> group(int s) => all
      .where((i) => gradeOf(i) == grade && bank[i][0] == subjects[s])
      .toList();
  int done(List<int> list) => list.where((i) => state(i) == 1).length;
  int get today => all.where((i) => db.getString('day$i') == day).length;
  @override
  void dispose() {
    name.dispose();
    task.dispose();
    ticker?.cancel();
    super.dispose();
  }

  void start(String t, List<int> list) {
    setState(() {
      title = t;
      ids = list;
      at = 0;
      points = 0;
      gained = 0;
      reset();
    });
  }

  void reset() {
    selected = -1;
    choices = [3, 4, 5, 6]..shuffle();
  }

  void answer(int n) {
    final id = ids[at];
    setState(() {
      selected = n;
      if (n == 3) {
        points++;
        if (!mastered(id)) gained += 10;
      }
      if (n == 3 || mastered(id)) db.setBool('mastered$id', true);
      db.setInt('q$id', n == 3 ? 1 : -1);
      db.setString('day$id', day);
    });
  }

  void close() => setState(() {
        ids = [];
        tab = 0;
      });
  Future<void> showPage(String p) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => p == 'Downloads'
                ? Shelf(db)
                : p == 'Past papers'
                    ? LibraryView(db)
                    : ProfilePage(db, p)));
    if (mounted) setState(() {});
  }

  bool get hidden => db.getBool('private') ?? false;
  String get display => hidden ? 'Student' : db.getString('name') ?? 'Student';
  Widget drawerMenu() => Drawer(
          child: SafeArea(
              child: ListView(padding: const EdgeInsets.all(16), children: [
        box([
          Align(
              alignment: Alignment.centerLeft,
              child: avatar(hidden ? null : db.getString('photo'), 32)),
          gap(),
          label(display, 21, Colors.white),
          gap(4),
          label('LankaStudent', 14, mint)
        ], purple),
        gap(),
        for (final entry in {
          'Account': Icons.person_outline,
          'Downloads': Icons.offline_pin_outlined,
          'Past papers': Icons.library_books_outlined,
          'Settings': Icons.settings_outlined,
          'Premium Plan': Icons.workspace_premium_outlined
        }.entries)
          ListTile(
              leading: Icon(entry.value, color: purple),
              title: label(entry.key),
              onTap: () {
                Navigator.pop(context);
                showPage(entry.key);
              }),
        gap(24),
        const Center(child: Text('Made by Ikkaoss  •  v0.3'))
      ])));
  Widget welcome() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          gap(24),
          box([
            Center(child: buddy()),
            gap(),
            Center(child: label('LankaStudent', 32, Colors.white)),
            gap(6),
            Center(child: label('O/L PRACTICE   •   BY IKKAOSS', 12, mint)),
            gap(),
          ], purple),
          gap(28),
          label('Meet Kavi, your study buddy.', 24),
          gap(10),
          const Text(
            'Try five questions a day. Kavi saves any you miss so you can practise them again.',
            style: TextStyle(fontSize: 16),
          ),
          gap(20),
          TextField(
            controller: name,
            maxLength: 18,
            decoration: const InputDecoration(
              filled: true,
              fillColor: Colors.white,
              labelText: 'Nickname (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          action('Start learning', () {
            setState(() {
              db.setString(
                'name',
                name.text.trim().isEmpty ? 'Student' : name.text.trim(),
              );
            });
          }),
          gap(),
          const Center(child: Text('No account needed • Saved on this device')),
        ],
      );
  Widget home() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          label('Hello, $display!', 28),
          gap(6),
          Text(
              'Grade ${db.getInt("grade") ?? 10}   /   ${languages[db.getInt("medium") ?? 0]}'),
          gap(12),
          Material(
              color: mint,
              borderRadius: BorderRadius.circular(18),
              child: ListTile(
                  leading: const Icon(Icons.library_books_outlined),
                  title: label(paperHeading[db.getInt('medium') ?? 0]),
                  subtitle: const Text('Grade 10 & 11   •   O/L'),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () => showPage('Past papers'))),
          gap(22),
          if (!(db.getBool("compact") ?? false))
            box([
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        label('DAILY GOAL', 12, mint),
                        gap(6),
                        label(
                          today >= 5 ? 'Goal reached!' : 'Five for today',
                          24,
                          Colors.white,
                        ),
                        gap(6),
                        Text(
                          '$today questions today',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  buddy(),
                ],
              ),
              gap(),
              LinearProgressIndicator(
                value: (today / 5).clamp(0.0, 1.0),
                color: mint,
                backgroundColor: Colors.white24,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
              gap(),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: mint,
                  foregroundColor: ink,
                ),
                onPressed: () {
                  final pool = all.where((i) => gradeOf(i) == grade);
                  final fresh = pool
                      .where((i) => db.getString('day$i') != day)
                      .toList()
                    ..shuffle();
                  final rest = pool.where((i) => !fresh.contains(i)).toList()
                    ..shuffle();
                  start(
                      'Grade $grade mix', [...fresh, ...rest].take(5).toList());
                },
                child: label('Grade $grade mixed quiz   →'),
              ),
            ], purple),
          gap(),
          if (missed.isNotEmpty) ...[
            action(
              'Review mistakes (${missed.length})',
              () => start('Review', missed),
            ),
            gap(),
          ],
          Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                  leading:
                      const Icon(Icons.offline_pin_outlined, color: purple),
                  title: label('Downloads & MCQ papers'),
                  subtitle: const Text('O/L Science • Auto-marked'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showPage('Downloads'))),
          gap(18),
          label('Choose your quiz', 21),
          gap(6),
          options(
              ['Grade 10', 'Grade 11'],
              grade - 10,
              (n) => setState(() {
                    quizGrade = n + 10;
                  })),
          gap(8),
          const Text('English • 5 questions per subject'),
          gap(12),
          for (int i = 0; i < subjects.length; i++) ...[
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: CircleAvatar(
                  backgroundColor: [
                    const Color(0xffe7e1ff),
                    mint,
                    const Color(0xffffe5ce),
                  ][i % 3],
                  child: Icon(icons[i], color: ink),
                ),
                title: label(subjects[i]),
                subtitle: Text('${done(group(i))}/5 correct • latest attempts'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => start('Grade $grade • ${subjects[i]}', group(i)),
              ),
            ),
            gap(10),
          ],
        ],
      );
  Widget notebook() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          label('Mistake notebook', 26),
          gap(),
          if (missed.isEmpty)
            box([
              label('All clear!'),
              gap(),
              const Text(
                'Missed questions appear here until you answer them correctly.',
              ),
              gap(),
              action('Choose a quiz', close),
            ])
          else ...[
            action(
                'Retry all (${missed.length})', () => start('Review', missed)),
            for (final i in missed) ...[
              gap(),
              box([
                label('${bank[i][0]}   /   ${bank[i][1]}', 14, purple),
                gap(),
                label(bank[i][2]),
                gap(),
                Text(bank[i][7]),
                TextButton(
                  onPressed: () => start('Retry', [i]),
                  child: const Text('Try again →'),
                ),
              ]),
            ],
          ],
        ],
      );
  Widget progress() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          label('Your progress', 26),
          gap(),
          box([
            if (!(db.getBool('quiet') ?? false))
              label('${all.where(mastered).length * 10 + paperXp(db)} XP', 30,
                  purple),
            if (!(db.getBool('quiet') ?? false))
              const Text(
                '10 XP the first time you get a question right. Repeats do not earn extra XP.',
              ),
            gap(),
            label(
                '${all.where((i) => state(i) != 0).length} of ${bank.length} quiz questions attempted'),
          ]),
          gap(),
          label('Marked papers • ${paperXp(db)} XP', 16, purple),
          gap(),
          label('Topics to revisit', 20),
          gap(),
          if (missed.isEmpty) const Text('No outstanding mistakes.'),
          for (final topic in missed.map((i) => bank[i][1]).toSet()) ...[
            action(
              'Practise $topic',
              () =>
                  start(topic, all.where((i) => bank[i][1] == topic).toList()),
            ),
            gap(10),
          ],
          gap(),
          const Text(
            'Original practice questions • Unofficial pilot\nProgress stays in this app or browser profile.',
          ),
        ],
      );
  final task = TextEditingController();
  Timer? ticker;
  int seconds = 1500;
  List<String> get tasks => db.getStringList('plan') ?? [];
  void change(List<String> next) => setState(() {
        db.setStringList('plan', next);
      });
  void toggle() {
    if (ticker != null) {
      ticker!.cancel();
      setState(() => ticker = null);
      return;
    }
    if (seconds == 0) seconds = 1500;
    final end = DateTime.now().add(Duration(seconds: seconds));
    setState(() {
      ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() {
          seconds = (end.difference(DateTime.now()).inMilliseconds / 1000)
              .ceil()
              .clamp(0, 1500);
          if (seconds == 0) {
            timer.cancel();
            ticker = null;
          }
        });
      });
    });
  }

  Widget planner() =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        label('Study plan', 26),
        gap(),
        box([
          label('FOCUS TIMER', 13, mint),
          gap(),
          label(
              '${(seconds ~/ 60).toString().padLeft(2, "0")}:${(seconds % 60).toString().padLeft(2, "0")}',
              42,
              Colors.white),
          if (seconds == 0) label('Session complete!', 16, mint),
          gap(),
          Row(children: [
            Expanded(
                child: action(
                    ticker != null
                        ? 'Pause'
                        : seconds == 1500 || seconds == 0
                            ? 'Start focus'
                            : 'Resume',
                    toggle)),
            IconButton(
                tooltip: 'Reset',
                color: Colors.white,
                onPressed: () {
                  ticker?.cancel();
                  setState(() {
                    ticker = null;
                    seconds = 1500;
                  });
                },
                icon: const Icon(Icons.refresh))
          ])
        ], ink),
        gap(),
        box([
          label('My checklist', 20),
          gap(),
          TextField(
              controller: task,
              maxLength: 70,
              decoration: const InputDecoration(
                  hintText: 'e.g. Review algebra at 5 pm')),
          action('Add task', () {
            final s = task.text.trim();
            if (s.isNotEmpty) {
              change([...tasks, s]);
              task.clear();
            }
          }),
          for (int i = 0; i < tasks.length; i++)
            ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tasks[i]),
                trailing: IconButton(
                    tooltip: 'Complete task',
                    onPressed: () => change(tasks..removeAt(i)),
                    icon: const Icon(Icons.check_circle_outline)))
        ])
      ]);
  Widget quiz() {
    if (at == ids.length)
      return box([
        Center(child: buddy()),
        gap(),
        label('Round complete!', 25),
        gap(),
        label('$points / ${ids.length} correct', 22, purple),
        if (!(db.getBool('quiet') ?? false)) label('+$gained XP this round'),
        gap(),
        Text(
          missed.isEmpty
              ? 'Your notebook is clear.'
              : '${missed.length} questions in your notebook.',
        ),
        gap(),
        if (missed.isNotEmpty)
          action('Retry mistakes', () => start('Review', missed)),
        gap(),
        action('Back home', close),
      ]);
    final q = bank[ids[at]];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: label('$title   ·   ${at + 1}/${ids.length}', 19)),
            IconButton(
              onPressed: close,
              tooltip: 'End round',
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        gap(),
        LinearProgressIndicator(
          value: (at + (selected < 0 ? 0 : 1)) / ids.length,
        ),
        gap(24),
        label('${q[0]}   /   ${q[1]}', 14, purple),
        options(
            ['✓ Tick', 'Underline'],
            underline ? 1 : 0,
            (n) => setState(() {
                  db.setBool('underline', n == 1);
                })),
        gap(),
        label(q[2], 23),
        gap(24),
        for (final n in choices) ...[
          Material(
            borderRadius: BorderRadius.circular(16),
            color: selected < 0
                ? Colors.white
                : n == 3
                    ? mint
                    : n == selected
                        ? const Color(0xffffdad6)
                        : Colors.white,
            child: ListTile(
              onTap: selected < 0 ? () => answer(n) : null,
              title: selected == n && underline
                  ? Text(q[n],
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                          decorationThickness: 3))
                  : label(q[n]),
              leading: label('ABCD'[choices.indexOf(n)], 15, purple),
              trailing: selected >= 0 && (n == 3 || selected == n)
                  ? Icon(n == 3 ? Icons.check : Icons.close)
                  : null,
            ),
          ),
          gap(10),
        ],
        if (selected >= 0) ...[
          box([
            label(selected == 3 ? 'Correct!' : 'Saved for review'),
            gap(8),
            Text(q[7]),
          ]),
          gap(),
          action(
            at + 1 == ids.length ? 'See results' : 'Next question',
            () => setState(() {
              at++;
              reset();
            }),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final intro = !db.containsKey('name'), playing = ids.isNotEmpty;
    return Scaffold(
      drawer: intro || playing ? null : drawerMenu(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: label('LankaStudent', 19, purple),
        centerTitle: true,
        actions: [
          if (!intro && !playing)
            IconButton(
                tooltip: 'Account',
                onPressed: () => showPage('Account'),
                icon: avatar(hidden ? null : db.getString('photo'), 17))
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 550),
            child: SingleChildScrollView(
              key: ValueKey('$intro/$tab/$playing/$at/$title'),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
              child: intro
                  ? welcome()
                  : playing
                      ? quiz()
                      : tab == 0
                          ? home()
                          : tab == 1
                              ? notebook()
                              : tab == 2
                                  ? progress()
                                  : planner(),
            ),
          ),
        ),
      ),
      bottomNavigationBar: intro || playing
          ? null
          : NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (i) => setState(() => tab = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bookmark_border),
                  label: 'Mistakes',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bar_chart),
                  label: 'Progress',
                ),
                NavigationDestination(
                    icon: Icon(Icons.timer_outlined), label: "Plan"),
              ],
            ),
    );
  }
}
