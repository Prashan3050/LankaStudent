import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';

Future<Uint8List> fetchPaper(String slug) async {
  if (!RegExp(r'^[a-z0-9-]+$').hasMatch(slug)) throw FormatException();
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  Future<Uint8List> get(Uri uri, int limit, [int hops = 0]) async {
    if (uri.scheme != 'https' ||
        !const {'pastpapers.wiki', 'cdn.pastpapers.wiki'}.contains(uri.host) ||
        uri.hasPort ||
        uri.userInfo.isNotEmpty) throw FormatException();
    final request = await client.getUrl(uri);
    request.followRedirects = false;
    final response = await request.close().timeout(const Duration(seconds: 24));
    if (response.isRedirect && hops < 3) {
      final location = response.headers.value(HttpHeaders.locationHeader);
      if (location == null) throw const FormatException();
      final target = uri.resolve(location);
      if (uri.path.startsWith('/download/') &&
          !target.path.startsWith('/download/')) throw const FormatException();
      return get(target, limit, hops + 1);
    }
    if (response.statusCode != 200 || response.contentLength > limit)
      throw HttpException('Unavailable');
    final bytes = BytesBuilder(copy: false);
    await for (final block in response.timeout(const Duration(seconds: 20))) {
      if (bytes.length + block.length > limit) throw const FormatException();
      bytes.add(block);
    }
    return bytes.takeBytes();
  }

  try {
    final page = utf8.decode(
        await get(Uri.https('pastpapers.wiki', '/$slug/'), 3000000),
        allowMalformed: true);
    final links = RegExp(
            r'''href\s*=\s*["'](https://pastpapers\.wiki/download/[^"'<>\s]+?\.pdf)["']''',
            caseSensitive: false)
        .allMatches(page)
        .map((m) => m[1]!)
        .toSet();
    if (links.length != 1)
      throw const FormatException(
          'Choose the right document on the source page.');
    final data = await get(Uri.parse(links.single), 40000000);
    if (!ascii
        .decode(data.take(5).toList(), allowInvalid: true)
        .startsWith('%PDF-')) throw const FormatException();
    return data;
  } finally {
    client.close(force: true);
  }
}
