part of 'main.dart';

Widget avatar(String? photo, [double size = 24]) => CircleAvatar(
    radius: size,
    backgroundColor: mint,
    child: photo == null
        ? Icon(Icons.person_rounded, size: size, color: purple)
        : ClipOval(
            child: Image.memory(base64Decode(photo),
                width: size * 2,
                height: size * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, e, s) => const Icon(Icons.person))));

class ProfilePage extends StatefulWidget {
  final SharedPreferences db;
  final String page;
  const ProfilePage(this.db, this.page, {super.key});
  @override
  State<ProfilePage> createState() => _ProfilePage();
}

class _ProfilePage extends State<ProfilePage> {
  SharedPreferences get db => widget.db;
  late final nick = TextEditingController(text: db.getString('name')),
      age = TextEditingController(text: db.getString('age')),
      school = TextEditingController(text: db.getString('school'));
  late int grade = db.getInt('grade') ?? 10, medium = db.getInt('medium') ?? 0;
  late String? photo = db.getString('photo');
  bool saving = false;
  @override
  void dispose() {
    nick.dispose();
    age.dispose();
    school.dispose();
    super.dispose();
  }

  void msg(String s) {
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  Future<void> pick() async {
    try {
      final file = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxHeight: 420,
          maxWidth: 420,
          imageQuality: 78);
      if (file == null) return;
      if (await file.length() > 450000) {
        msg('Please choose a smaller JPG or PNG.');
        return;
      }
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes,
          targetWidth: 240, allowUpscaling: false);
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      if (data == null || data.lengthInBytes > 450000) {
        msg('Choose a smaller photo.');
        return;
      }
      if (mounted)
        setState(() => photo = base64Encode(data.buffer.asUint8List()));
    } catch (_) {
      msg('Could not read photo. Please try a JPG or PNG.');
    }
  }

  Future<void> save() async {
    final a = int.tryParse(age.text.trim()) ?? 0;
    if (nick.text.trim().isEmpty) {
      msg('Enter a nickname.');
      return;
    }
    if (age.text.isNotEmpty && (a < 1 || a > 120)) {
      msg('Enter an age from 1 to 120 or leave it blank.');
      return;
    }
    setState(() => saving = true);
    try {
      final ok = await Future.wait([
        db.setString('name', nick.text.trim()),
        db.setString('age', age.text.trim()),
        db.setString('school', school.text.trim()),
        db.setInt('grade', grade),
        db.setInt('medium', medium),
        if (photo != null) db.setString('photo', photo!) else db.remove('photo')
      ]);
      if (ok.contains(false)) throw Exception();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      msg('Could not save all changes. Check available storage.');
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> go(String p) async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => ProfilePage(db, p)));
    if (mounted) setState(() {});
  }

  Widget row(String title, IconData icon) => ListTile(
      leading: Icon(icon, color: purple),
      title: label(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => go(title));
  Widget toggle(String k, String title, String hint) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: label(title),
      subtitle: Text(hint),
      value: db.getBool(k) ?? false,
      onChanged: (v) => setState(() {
            db.setBool(k, v);
          }));
  Future<void> clear() async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Clear personal details?'),
                content: const Text(
                    'This removes your nickname, age, school and photo. Your practice history, grade and medium stay on this device.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancel')),
                  TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Clear details'))
                ]));
    if (yes != true) return;
    for (final k in ['photo', 'age', 'school']) {
      await db.remove(k);
    }
    await db.setString('name', 'Student');
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.page;
    return Scaffold(
        appBar: AppBar(title: label(p, 20)),
        body: p == 'Premium Plan'
            ? null
            : Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child:
                        ListView(padding: const EdgeInsets.all(18), children: [
                      if (p == 'Account') ...[
                        box([
                          Center(child: avatar(db.getString('photo'), 44)),
                          gap(),
                          Center(
                              child:
                                  label(db.getString('name') ?? 'Student', 22)),
                          gap(6),
                          Center(
                              child: Text(
                                  'Grade ${db.getInt("grade") ?? 10}   •   ${languages[db.getInt("medium") ?? 0]}')),
                          if ((db.getString('school') ?? '').isNotEmpty)
                            Center(child: Text(db.getString('school')!)),
                          if ((db.getString('age') ?? '').isNotEmpty)
                            Center(child: Text('Age ${db.getString("age")}'))
                        ]),
                        gap(),
                        box([
                          row('Edit account', Icons.edit_outlined),
                          row('Security & privacy', Icons.shield_outlined),
                          row('Premium Plan', Icons.workspace_premium_outlined)
                        ])
                      ] else if (p == 'Edit account')
                        box([
                          Center(child: avatar(photo, 46)),
                          TextButton(
                              onPressed: pick,
                              child: const Text('Change photo')),
                          if (photo != null)
                            TextButton(
                                onPressed: () => setState(() => photo = null),
                                child: const Text('Remove photo')),
                          TextField(
                              controller: nick,
                              maxLength: 18,
                              decoration:
                                  const InputDecoration(labelText: 'Nickname')),
                          TextField(
                              controller: age,
                              keyboardType: TextInputType.number,
                              maxLength: 3,
                              decoration: const InputDecoration(
                                  labelText: 'Age (optional)')),
                          TextField(
                              controller: school,
                              maxLength: 80,
                              decoration: const InputDecoration(
                                  labelText: 'School (optional)')),
                          gap(),
                          label('Grade'),
                          options(['10', '11'], grade - 10,
                              (n) => setState(() => grade = n + 10)),
                          gap(),
                          label('Paper medium'),
                          options(languages, medium,
                              (n) => setState(() => medium = n)),
                          gap(),
                          const Text(
                              'Saved on this device. Leave personal details blank on shared devices.'),
                          gap(),
                          FilledButton(
                              onPressed: saving ? null : save,
                              child: const Text('Save changes'))
                        ])
                      else if (p == 'Settings')
                        box([
                          toggle('compact', 'Compact home',
                              'Hide the daily goal card.'),
                          toggle('quiet', 'Hide XP',
                              'Keep points off the Progress screen.'),
                          row('Account', Icons.person_outline),
                          row('Security & privacy', Icons.shield_outlined)
                        ])
                      else
                        box([
                          label('Local profile', 20),
                          gap(),
                          const Text(
                              'Anyone who can open this app can view your profile. Use your device lock to restrict access. No cloud login is connected.'),
                          toggle('private', 'Hide identity',
                              'Use a generic name and icon on Home and in the menu.'),
                          gap(),
                          OutlinedButton(
                              onPressed: clear,
                              child: const Text('Clear personal details'))
                        ])
                    ]))));
  }
}
