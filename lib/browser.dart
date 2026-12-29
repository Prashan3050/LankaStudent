import 'dart:js_interop';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;
import 'package:http/http.dart' as http;

Future<web.Cache> cache() => web.window.caches.open('lanka-papers-v1').toDart;
Future<Uint8List> readPaper(String slug, bool offline) async {
  if (offline) {
    final response = await (await cache()).match('/saved/$slug'.toJS).toDart;
    if (response == null || response.isUndefinedOrNull)
      throw StateError('Missing');
    return (await response.arrayBuffer().toDart).toDart.asUint8List();
  }
  final res = await http.get(Uri.base.resolve('/paper/$slug'),
      headers: {'X-Lanka': 'read'}).timeout(const Duration(seconds: 75));
  if (res.statusCode != 200 ||
      !res.headers['content-type'].toString().contains('application/pdf'))
    throw FormatException();
  return res.bodyBytes;
}

Future<void> keep(String slug, Uint8List data) async {
  await (await cache())
      .put('/saved/$slug'.toJS, web.Response(data.toJS))
      .toDart;
}

Future<void> discard(String slug) async {
  await (await cache()).delete('/saved/$slug'.toJS).toDart;
}

class Viewer extends StatefulWidget {
  final Uint8List data;
  const Viewer(this.data, {super.key});
  @override
  State<Viewer> createState() => _Viewer();
}

class _Viewer extends State<Viewer> {
  late final String url = web.URL.createObjectURL(web.Blob(
      [widget.data.toJS].toJS, web.BlobPropertyBag(type: 'application/pdf')));
  @override
  void dispose() {
    web.URL.revokeObjectURL(url);
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (e) {
        final f = e as web.HTMLIFrameElement;
        f.title = 'Exam paper';
        f.style.border = '0';
        f.src = 'reader.html#$url';
      });
}
