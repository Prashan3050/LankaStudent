part of 'main.dart';

const languages = ['English', 'සිංහල', 'தமிழ்'];
const paperHeading = [
  'Past papers',
  'පසුගිය ප්‍රශ්න පත්‍ර',
  'கடந்தகால வினாத்தாள்கள்'
];
const grades = ['Grade', 'ශ්‍රේණිය', 'தரம்'];
Widget options(List<String> names, int current, ValueChanged<int> change) =>
    Wrap(spacing: 8, runSpacing: 4, children: [
      for (int i = 0; i < names.length; i++)
        ChoiceChip(
            showCheckmark: false,
            selected: current == i,
            selectedColor: purple,
            label: Text(names[i],
                style: TextStyle(
                    color: current == i ? Colors.white : ink,
                    fontWeight: FontWeight.w600)),
            onSelected: (_) => change(i))
    ]);

class LibraryView extends StatefulWidget {
  final SharedPreferences db;
  const LibraryView(this.db, {super.key});
  @override
  State<LibraryView> createState() => _Library();
}

class _Library extends State<LibraryView> {
  late int g = widget.db.getInt('grade') ?? 10,
      m = widget.db.getInt('medium') ?? 0;
  String search = '';
  final field = TextEditingController();
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void switchTo(int grade, int medium) => setState(() {
        g = grade;
        m = medium;
        field.clear();
        search = '';
      });
  @override
  Widget build(BuildContext context) {
    final available = [
      for (int i = 0; i < titles.length; i++)
        if ((sources[i][g - 10].isNotEmpty ||
                g == 11 && sources[i][2].isNotEmpty) &&
            titles[i].any((v) => v.toLowerCase().contains(search)))
          i
    ];
    return Scaffold(
        appBar: AppBar(title: label(paperHeading[m], 19), actions: [
          IconButton(
              tooltip: 'Downloads',
              icon: const Icon(Icons.download_for_offline_outlined),
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => Shelf(widget.db))))
        ]),
        body: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 580),
                child: ListView(padding: const EdgeInsets.all(18), children: [
                  box([
                    options(['${grades[m]} 10', '${grades[m]} 11'], g - 10,
                        (i) => switchTo(10 + i, m)),
                    gap(6),
                    options(languages, m, (i) => switchTo(g, i)),
                    gap(12),
                    TextField(
                        controller: field,
                        onChanged: (v) =>
                            setState(() => search = v.trim().toLowerCase()),
                        decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search),
                            border: const OutlineInputBorder(),
                            hintText: [
                              'Search subjects',
                              'විෂය සොයන්න',
                              'பாடத்தைத் தேடுக'
                            ][m]))
                  ]),
                  gap(),
                  Text([
                    'Choose a subject • Online sources',
                    'විෂයක් තෝරන්න • මාර්ගගත මූලාශ්‍ර',
                    'பாடத்தைத் தேர்ந்தெடுக்கவும் • இணையம்'
                  ][m]),
                  gap(),
                  if (available.isEmpty) const Text('No matching subjects'),
                  for (final i in available) ...[
                    Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        child: ListTile(
                            leading: CircleAvatar(
                                backgroundColor:
                                    i % 2 == 0 ? mint : const Color(0xffe7e1ff),
                                child: Icon(
                                    i == 0
                                        ? Icons.calculate_outlined
                                        : i == 1
                                            ? Icons.science_outlined
                                            : Icons.menu_book,
                                    color: ink)),
                            title: label(titles[i][m], 15),
                            subtitle: m == 0 ? null : Text(titles[i][0]),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => PaperList(i, g, m))))),
                    gap(9)
                  ]
                ]))));
  }
}

class PaperList extends StatefulWidget {
  final int i, g, m;
  const PaperList(this.i, this.g, this.m, {super.key});
  @override
  State<PaperList> createState() => _PaperList();
}

class _PaperList extends State<PaperList> {
  int kind = -1;
  Future<void> open(String link) async {
    try {
      if (await launchUrl(Uri.parse(link),
          mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (mounted)
      showDialog(
          context: context,
          builder: (c) => AlertDialog(
              title: const Text('Copy link to your browser'),
              content: SelectableText(link)));
  }

  Widget line(String text, String info, String url) => Card(
      color: Colors.white,
      elevation: 0,
      child: ListTile(
          title: label(text, 15),
          subtitle: Text(info),
          trailing: const Icon(Icons.open_in_new, size: 19, color: purple),
          onTap: () => open(url)));
  @override
  Widget build(BuildContext context) {
    final i = widget.i, g = widget.g, m = widget.m;
    final matched = papers
        .where((p) => p.$1 == i && p.$2 == g && (p.$3 == m || p.$3 == 3))
        .toList();
    final items = matched.where((p) => kind < 0 || p.$5 == kind).toList();
    final off = i < 8 ? ministry[(g - 10) * 3 + m][i] : 0;
    final terms = [
      ['O/L', 'Term 1', 'Term 2', 'Term 3'],
      ['සා.පෙළ', '1 වාරය', '2 වාරය', '3 වාරය'],
      ['சா/த', 'தவணை 1', 'தவணை 2', 'தவணை 3']
    ][m];
    final archive = [
      'Browse archives • medium availability varies',
      'සියලුම මාධ්‍ය • ලේඛනාගාර',
      'அனைத்து மொழிகளும் • தொகுப்புகள்'
    ][m];
    return Scaffold(
        appBar: AppBar(title: Text(titles[i][m])),
        body: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 580),
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  label('${grades[m]} $g   /   ${languages[m]}', 19, purple),
                  gap(),
                  if (off != 0)
                    line('e-Thaksalawa', paperHeading[m],
                        'https://e-thaksalawa.moe.gov.lk/lcms/course/section.php?id=$off'),
                  if (matched.isNotEmpty) ...[
                    Wrap(spacing: 6, children: [
                      for (final k in [
                        -1,
                        ...(matched.map((p) => p.$5).toSet().toList()..sort())
                      ])
                        ChoiceChip(
                            label: Text(k < 0
                                ? ['All', 'සියල්ල', 'அனைத்தும்'][m]
                                : terms[k]),
                            selected: k == kind,
                            onSelected: (_) => setState(() => kind = k))
                    ]),
                    gap(),
                    label('Past Papers WiKi   ·   ${items.length}', 14, purple)
                  ] else
                    Text([
                      'No individual links indexed for this medium yet.',
                      'මෙම මාධ්‍යයට තනි පත්‍ර තවම නැත.',
                      'இந்த மொழியில் தனி இணைப்புகள் இன்னும் இல்லை.'
                    ][m]),
                  for (final p in items)
                    Card(
                        color: Colors.white,
                        elevation: 0,
                        child: ListTile(
                            title: label('${p.$4}  ·  ${terms[p.$5]}', 15),
                            subtitle: Text([
                              if (p.$6.isNotEmpty) p.$6,
                              if (p.$3 == 3) titles[i][0] else languages[m],
                              if (keys.containsKey(p.$7))
                                'Auto-marked • 40 MCQs'
                            ].join(' • ')),
                            trailing: Icon(
                                keys.containsKey(p.$7)
                                    ? Icons.fact_check
                                    : Icons.picture_as_pdf_outlined,
                                color: purple),
                            onTap: () => read(context, p))),
                  gap(),
                  label(archive, 14),
                  gap(6),
                  for (final j in [g - 10, if (g == 11) 2])
                    if (sources[i][j].isNotEmpty)
                      line(
                          j == 2
                              ? 'GCE O/L • ${titles[i][0]}'
                              : 'Grade $g • ${titles[i][0]}',
                          'Past Papers WiKi',
                          'https://pastpapers.wiki/${sources[i][j]}/'),
                  gap(30)
                ]))));
  }
}
