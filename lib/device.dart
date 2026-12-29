import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'cloud.dart';

const bridge = MethodChannel('lk.ikkaoss.reader');
Future<File> pdfFile(String slug) async {
  if (!RegExp(r'^[a-z0-9-]+$').hasMatch(slug)) throw FormatException();
  return File('${await bridge.invokeMethod<String>("storage")}/$slug.pdf');
}

Future<Uint8List> readPaper(String slug, bool offline) async =>
    offline ? (await pdfFile(slug)).readAsBytes() : fetchPaper(slug);
Future<void> keep(String slug, Uint8List data) async {
  final f = await pdfFile(slug);
  final tmp = File('${f.path}.part');
  await tmp.writeAsBytes(data, flush: true);
  await tmp.rename(f.path);
}

Future<void> discard(String slug) async {
  final f = await pdfFile(slug);
  if (await f.exists()) await f.delete();
}

class Viewer extends StatefulWidget {
  final Uint8List data;
  const Viewer(this.data, {super.key});
  @override
  State<Viewer> createState() => _Viewer();
}

class _Viewer extends State<Viewer> {
  int at = 0, total = 0;
  Uint8List? image;
  bool error = false;
  String? path;
  @override
  void initState() {
    super.initState();
    render();
  }

  Future<void> render() async {
    try {
      if (path == null) {
        final file = File(
            '${Directory.systemTemp.path}/ls-${DateTime.now().microsecondsSinceEpoch}.pdf');
        await file.writeAsBytes(widget.data);
        if (!mounted) {
          await file.delete();
          return;
        }
        path = file.path;
      }
      final r = await bridge.invokeMapMethod<String, dynamic>(
          'page', {'file': path, 'index': at});
      if (mounted)
        setState(() {
          total = r!['count'];
          image = r['bytes'];
        });
    } catch (_) {
      if (mounted) setState(() => error = true);
    }
  }

  @override
  void dispose() {
    if (path != null) File(path!).delete().ignore();
    super.dispose();
  }

  void move(int d) {
    setState(() {
      at += d;
      image = null;
    });
    render();
  }

  @override
  Widget build(BuildContext context) => error
      ? const Center(child: Text('Unable to display this PDF. Try the source.'))
      : image == null
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Expanded(
                  child: InteractiveViewer(
                      key: ValueKey(at),
                      maxScale: 6,
                      child: Center(child: Image.memory(image!)))),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton(
                    onPressed: at > 0 ? () => move(-1) : null,
                    icon: const Icon(Icons.chevron_left)),
                Text('${at + 1} / $total'),
                IconButton(
                    onPressed: at + 1 < total ? () => move(1) : null,
                    icon: const Icon(Icons.chevron_right))
              ])
            ]);
}
