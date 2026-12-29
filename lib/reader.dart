part of 'main.dart';

typedef Paper = (int, int, int, int, int, String, String);
// Department of Examinations, O/L Science I. Archived marking schemes,
// English medium, via Past Papers WiKi. * accepts any marked option.
const keys = {
  '20252026-o-l-science-past-paper-english-medium':
      '1323312244 x32*213114 3224324412 4312414431',
  '20242025-o-l-science-past-paper-english-medium':
      '*433223233 1441133234 24231123*3 2413214112',
  '20232024-o-l-science-past-paper-and-answers-english-medium':
      '24421213*3 3232124121 422*4y2133 12334341*1'
};
String choicesFor(String key, int i) {
  final v = key.replaceAll(' ', '')[i];
  return {'x': '12', 'y': '23', '*': '1234'}[v] ?? v;
}

int paperXp(SharedPreferences db) => keys.keys.fold<int>(
    0, (v, k) => v + 10 * (db.getStringList('earned:$k') ?? []).length);
String paperName(Paper p) =>
    '${p.$4} • ${titles[p.$1][0]} • ${p.$5 == 0 ? "O/L" : "Term ${p.$5}"}';
Future<void> read(BuildContext c, Paper p) =>
    Navigator.push(c, MaterialPageRoute(builder: (_) => Reader(p)));

class Shelf extends StatefulWidget {
  final SharedPreferences db;
  const Shelf(this.db, {super.key});
  @override
  State<Shelf> createState() => _Shelf();
}

class _Shelf extends State<Shelf> {
  @override
  Widget build(BuildContext c) {
    final saved =
        papers.where((p) => widget.db.getBool('saved:${p.$7}') == true);
    return Scaffold(
        appBar: AppBar(title: const Text('Downloads')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (saved.isEmpty)
            box([
              label('No saved papers yet'),
              gap(),
              const Text(
                  'Open a paper online and tap Download. Saved PDFs stay on this device until removed or app data is cleared.')
            ]),
          for (final p in saved)
            Card(
                child: ListTile(
                    leading: const Icon(Icons.offline_pin, color: purple),
                    title: Text(paperName(p)),
                    subtitle:
                        Text(p.$3 == 3 ? titles[p.$1][0] : languages[p.$3]),
                    onTap: () async {
                      await read(c, p);
                      if (mounted) setState(() {});
                    })),
          gap(),
          label('Auto-marked • Science I', 19),
          gap(6),
          const Text('Grade 11 • English medium • 40 questions'),
          for (final p in papers.where((p) => keys.containsKey(p.$7)))
            ListTile(
                title: Text(paperName(p)),
                trailing: const Icon(Icons.arrow_forward),
                onTap: () async {
                  await read(c, p);
                  if (mounted) setState(() {});
                })
        ]));
  }
}

class Reader extends StatefulWidget {
  final Paper p;
  const Reader(this.p, {super.key});
  @override
  State<Reader> createState() => _Reader();
}

class _Reader extends State<Reader> {
  String get slug => widget.p.$7;
  String? get keyText => keys[slug];
  late SharedPreferences db;
  final notes = TextEditingController();
  Uint8List? bytes;
  bool failed = false,
      saved = false,
      ready = false,
      working = false,
      expanded = false,
      underline = false;
  int current = 0;
  List<int> marks = List.filled(40, 0, growable: true);
  bool submitted = false;
  int earned = 0;
  bool correct(int i) =>
      marks[i] > 0 && choicesFor(keyText!, i).contains('${marks[i]}');
  int get count => marks.where((v) => v > 0).length;
  int get score => List.generate(40, (i) => i).where(correct).length;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> load({bool network = false}) async {
    if (!ready) {
      db = await SharedPreferences.getInstance();
      if (!mounted) return;
      notes.text = db.getString('note:$slug') ?? '';
      marks = db.getStringList('sheet:$slug')?.map(int.parse).toList() ?? marks;
      submitted = db.getBool('submitted:$slug') ?? false;
      saved = db.getBool('saved:$slug') ?? false;
      underline = db.getBool('underline') ?? false;
      ready = true;
    }
    setState(() {
      failed = false;
    });
    try {
      final data = await pdf.readPaper(slug, saved && !network);
      if (!mounted) return;
      if (network && saved) {
        await pdf.keep(slug, data);
      }
      if (mounted) setState(() => bytes = data);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> save() async {
    if (working) return;
    if (saved) {
      final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
                  title: const Text('Remove offline PDF?'),
                  content: const Text('Your answers and notes will stay.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: const Text('Cancel')),
                    TextButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('Remove'))
                  ]));
      if (!mounted || ok != true) return;
    }
    setState(() => working = true);
    try {
      if (saved) {
        await pdf.discard(slug);
      } else {
        await pdf.keep(slug, bytes!);
      }
      await db.setBool('saved:$slug', !saved);
      saved = !saved;
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                saved ? 'Saved for offline study' : 'Offline copy removed')));
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Storage unavailable. Check available space.')));
    }
    if (mounted) setState(() => working = false);
  }

  void persist() {
    db.setStringList('sheet:$slug', marks.map((i) => '$i').toList());
  }

  Future<void> submit() async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Submit Paper I?'),
                content: Text(
                    '$count of 40 answered. Blank questions earn no marks.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Back')),
                  TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Mark paper'))
                ]));
    if (!mounted || ok != true) return;
    final previous = (db.getStringList('earned:$slug') ?? []).toSet();
    final old = previous.length;
    for (int i = 0; i < 40; i++) {
      if (correct(i)) previous.add('$i');
    }
    db.setStringList('earned:$slug', previous.toList());
    db.setBool('submitted:$slug', true);
    setState(() {
      earned = 10 * (previous.length - old);
      submitted = true;
      expanded = true;
    });
  }

  Widget answer(int n) {
    final active = marks[current] == n;
    return Expanded(
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(30, 44),
                    backgroundColor: active ? mint : Colors.white),
                onPressed: submitted
                    ? null
                    : () => setState(() {
                          marks[current] = active ? 0 : n;
                          persist();
                        }),
                child: Text('${active && !underline ? "✓ " : ""}$n',
                    style: TextStyle(
                        color: ink,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        decoration: active && underline
                            ? TextDecoration.underline
                            : null,
                        decorationThickness: 3)))));
  }

  Widget panel() => Material(
      color: Colors.white,
      child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(
                child: TextButton(
                    onPressed: () => setState(() => expanded = !expanded),
                    child: Text(expanded
                        ? 'View paper'
                        : 'Sheet • $count/${marks.length}')),
              ),
              IconButton(
                  tooltip: 'Tick or underline',
                  onPressed: () => setState(() {
                        underline = !underline;
                        db.setBool('underline', underline);
                      }),
                  icon: Icon(underline ? Icons.format_underlined : Icons.done)),
              if (keyText != null && !submitted)
                TextButton(
                    onPressed: count == 0 ? null : submit,
                    child: const Text('Submit')),
              if (submitted) label('$score/40', 16, purple)
            ]),
            Row(children: [
              IconButton(
                  onPressed:
                      current == 0 ? null : () => setState(() => current--),
                  icon: const Icon(Icons.chevron_left)),
              label('Q${current + 1}', 14),
              for (int n = 1; n <= 4; n++) answer(n),
              IconButton(
                  onPressed: current + 1 == marks.length
                      ? null
                      : () => setState(() => current++),
                  icon: const Icon(Icons.chevron_right))
            ]),
            if (submitted)
              Text(correct(current)
                  ? 'Correct'
                  : 'Accepted choices: ${choicesFor(keyText!, current).split("").join(" or ")}'),
          ])));
  Widget sheet() => ListView(padding: const EdgeInsets.all(14), children: [
        if (submitted)
          box([
            label('$score / 40   •   ${(score * 2.5).toStringAsFixed(1)}%', 23),
            gap(),
            label('+$earned XP this session', 16, purple),
            const Text(
                'Green = correct. Select a number to review it. Each question earns XP once.'),
            TextButton(
                onPressed: () => setState(() {
                      submitted = false;
                      earned = 0;
                      db.setBool('submitted:$slug', false);
                      marks.fillRange(0, 40, 0);
                      persist();
                      current = 0;
                    }),
                child: const Text('Start fresh attempt'))
          ], mint)
        else
          Text(keyText == null
              ? 'Self-study • No verified key. Your answers and notes are saved locally.'
              : 'Paper I • 40 MCQs • 10 XP per new correct answer.'),
        gap(),
        Wrap(spacing: 4, runSpacing: 5, children: [
          for (int i = 0; i < marks.length; i++)
            SizedBox(
                width: 48,
                height: 46,
                child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        side: BorderSide(
                            color: i == current ? purple : Colors.transparent,
                            width: 2),
                        backgroundColor: submitted
                            ? (correct(i) ? mint : const Color(0xffffded7))
                            : marks[i] != 0
                                ? mint
                                : Colors.white),
                    onPressed: () => setState(() => current = i),
                    child: label('${i + 1}', 14)))
        ]),
        if (keyText == null && marks.length < 100)
          TextButton(
              onPressed: () => setState(() {
                    marks.addAll(List.filled(10, 0));
                    persist();
                  }),
              child: const Text('Add 10 questions')),
        gap(),
        TextField(
            controller: notes,
            minLines: 4,
            maxLines: 10,
            maxLength: 12000,
            decoration: const InputDecoration(
                filled: true,
                fillColor: Colors.white,
                labelText: 'Written answers & notes',
                border: OutlineInputBorder()),
            onChanged: (s) => db.setString('note:$slug', s)),
        gap(36)
      ]);
  @override
  Widget build(BuildContext context) {
    final source = Uri.https('pastpapers.wiki', '/$slug/');
    return Scaffold(
        appBar: AppBar(
            title:
                Text(paperName(widget.p), style: const TextStyle(fontSize: 15)),
            actions: [
              if (bytes != null || saved)
                IconButton(
                    tooltip: saved ? 'Remove offline copy' : 'Download',
                    onPressed: working ? null : save,
                    icon: Icon(saved ? Icons.offline_pin : Icons.download)),
              IconButton(
                  tooltip: 'Past Papers WiKi source',
                  onPressed: () =>
                      launchUrl(source, mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.open_in_new))
            ]),
        body: SafeArea(
            child: Column(children: [
          if (bytes != null)
            SizedBox(
                height: 32,
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(saved ? 'Offline copy' : 'Past Papers WiKi',
                      style: const TextStyle(fontSize: 12)),
                  if (!saved)
                    TextButton(
                        style: TextButton.styleFrom(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10)),
                        onPressed: working ? null : save,
                        child: Text(working ? 'Saving…' : 'Download'))
                ])),
          Expanded(
              child: IndexedStack(
                  index: expanded ? 1 : 0,
                  sizing: StackFit.expand,
                  children: [
                bytes != null
                    ? pdf.Viewer(bytes!)
                    : failed
                        ? Center(
                            child: SingleChildScrollView(
                                padding: const EdgeInsets.all(20),
                                child: box([
                                  label('PDF unavailable', 20),
                                  gap(),
                                  const Text(
                                      'This page may contain multiple files or require a browser. Check the source or retry online.'),
                                  gap(),
                                  action(
                                      'Open source',
                                      () => launchUrl(source,
                                          mode:
                                              LaunchMode.externalApplication)),
                                  TextButton(
                                      onPressed: () => load(network: true),
                                      child: const Text('Retry online'))
                                ])))
                        : const Center(child: CircularProgressIndicator()),
                if (ready) sheet() else const SizedBox()
              ])),
          if (ready) panel()
        ])));
  }
}
