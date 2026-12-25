@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:jaspr_anatomy/inspect.dart';
import 'package:test/test.dart';

String dataScript(String typeName) {
  final snapshot = AnatomySnapshot(
    types: [ComponentType(name: typeName)],
    roots: [AnatomyNode.component(type: 0)],
  );
  return '<script type="application/json" id="$anatomyDataId" data-root="/app">${snapshot.encode()}</script>';
}

/// Sends every request to a local server, which answers for all addresses.
class _LocalClient implements HttpClient {
  _LocalClient(this.port);

  final int port;
  final HttpClient _client = HttpClient();

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    final request = await _client.getUrl(url.replace(scheme: 'http', host: '127.0.0.1', port: port));
    request.headers.set('x-asked-for', '$url');
    return request;
  }

  @override
  void close({bool force = false}) => _client.close(force: force);

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('extractSnapshot', () {
    String? typeIn(String html) => extractSnapshot(html)?.types.single.name;

    test('reads the script the server added, not text that looks like it', () {
      final page = dataScript('Page');
      final other = dataScript('Other');

      expect(typeIn('<body>$page</body>'), 'Page');
      expect(typeIn('<body><!-- $other -->$page</body>'), 'Page');
      expect(typeIn('<body>$page<!-- $other --></body>'), 'Page');
      expect(typeIn("<body><p title='$other'></p>$page</body>"), 'Page');
      expect(typeIn('<body><textarea>$other</textarea>$page</body>'), 'Page');
      expect(typeIn('<body><!-- <script id="$anatomyDataId"> -->$page</body>'), 'Page');
    });

    test('finds nothing in a page without the script', () {
      expect(typeIn('<body><!-- ${dataScript('Other')} --></body>'), isNull);
      expect(typeIn('<body><div id="$anatomyDataId">{}</div></body>'), isNull);
    });
  });

  group('Inspector', () {
    late HttpServer server;
    late Inspector inspector;

    /// Page bodies and, for values that start with `->`, redirects.
    late Map<String, String> site;

    /// The value of the configured header in each request, by address.
    late Map<String, String?> requests;

    setUp(() async {
      site = {};
      requests = {};
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final url = request.headers.value('x-asked-for')!;
        requests[url] = request.headers.value('x-api-key');
        final answer = site[url] ?? '';
        if (answer.startsWith('->')) {
          request.response
            ..statusCode = HttpStatus.found
            ..headers.set('location', answer.substring(2));
        } else {
          request.response.write('<body>$answer${dataScript('Page')}</body>');
        }
        await request.response.close();
      });
      inspector = Inspector(headers: {'x-api-key': 'key'}, client: _LocalClient(server.port));
    });

    tearDown(() async {
      inspector.close();
      await server.close(force: true);
    });

    test('follows a redirect on the same origin with the configured headers', () async {
      site['https://app.test/old'] = '->/new';
      final page = await inspector.fetch(Uri.parse('https://app.test/old'));

      expect(page.snapshot.types.single.name, 'Page');
      expect(requests, {'https://app.test/old': 'key', 'https://app.test/new': 'key'});
    });

    test('does not send the configured headers to another origin', () async {
      site['https://app.test/'] = '->https://www.app.test/';
      site['https://www.app.test/'] = '->http://www.app.test:443/';
      await inspector.fetch(Uri.parse('https://app.test/'));

      expect(requests, {
        'https://app.test/': 'key',
        'https://www.app.test/': null,
        'http://www.app.test:443/': null,
      });
    });

    test('gives up on endless and unusable redirects', () async {
      site['https://app.test/loop'] = '->/loop';
      site['https://app.test/file'] = '->file:///etc/hosts';

      await expectLater(inspector.fetch(Uri.parse('https://app.test/loop')), throwsA(isA<InspectException>()));
      await expectLater(inspector.fetch(Uri.parse('https://app.test/file')), throwsA(isA<InspectException>()));
    });

    test('a crawl stays on the origin, scheme included', () async {
      site['https://app.test/'] =
          '<a href="http://app.test:443/plain">a</a><a href="/away">b</a><a href="/about">c</a>';
      site['https://app.test/away'] = '->https://other.test/';
      final skipped = <String>[];
      final pages = await inspector.crawl(
        [Uri.parse('https://app.test/')],
        limit: 10,
        onSkip: (url, reason) => skipped.add('$url'),
      );

      expect([for (final page in pages) '${page.url}'], ['https://app.test/', 'https://app.test/about']);
      expect(skipped, ['https://app.test/away']);
      expect(requests.keys, ['https://app.test/', 'https://app.test/away', 'https://app.test/about']);
    });

    test('a crawl may go where the start page redirects', () async {
      site['http://app.test/'] = '->https://app.test/';
      site['https://app.test/'] = '<a href="/about">a</a>';
      site['http://app.test/about'] = '->https://app.test/about';
      final pages = await inspector.crawl([Uri.parse('http://app.test/')], limit: 10);

      expect([for (final page in pages) '${page.url}'], ['http://app.test/', 'http://app.test/about']);
      expect(requests['https://app.test/about'], isNull);
    });
  });

  test('the command prints JSON without raw control characters', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final name = 'Card${String.fromCharCode(0x1b)}${String.fromCharCode(0x9b)}';
    server.listen((request) async {
      request.response
        ..headers.contentType = ContentType.html
        ..write(dataScript(name));
      await request.response.close();
    });
    final result = await Process.run(
      Platform.resolvedExecutable,
      ['bin/inspect.dart', '--json', 'http://127.0.0.1:${server.port}/'],
      stdoutEncoding: utf8,
    );

    expect(result.exitCode, 0, reason: '${result.stderr}');
    final output = result.stdout as String;
    expect(output, isNot(matches(RegExp(r'[\x00-\x09\x0b-\x1f\x7f-\x9f]'))));
    final components = (jsonDecode(output) as Map<String, Object?>)['components']! as List<Object?>;
    expect((components.single! as Map<String, Object?>)['name'], name);
  });
}
