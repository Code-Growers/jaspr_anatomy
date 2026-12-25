@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:jaspr_anatomy/src/overlay/dom.dart';
import 'package:jaspr_anatomy/src/protocol.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

void main() {
  tearDown(() => web.document.body!.innerHTML = ''.toJS);

  group('scriptById', () {
    web.Element? find() => scriptById(anatomyDataId, type: 'application/json');

    test('passes over page content that carries the id', () {
      web.document.body!.innerHTML =
          '<div id="$anatomyDataId" data-editor="x">{}</div>'
                  '<script id="$anatomyDataId" type="text/plain">{}</script>'
              .toJS;
      expect(find(), isNull);

      final script = web.document.createElement('script') as web.HTMLScriptElement
        ..id = anatomyDataId
        ..type = 'application/json';
      web.document.body!.appendChild(script);
      expect(find(), script);
    });

    test('takes the last script', () {
      web.document.body!.innerHTML =
          '<script id="$anatomyDataId" type="application/json">1</script>'
                  '<script id="$anatomyDataId" type="application/json">2</script>'
              .toJS;
      expect(find()!.textContent, '2');
    });
  });

  test('isSafeLink accepts editor links and refuses addresses that run or embed content', () {
    expect(isSafeLink('vscode://file//app/lib/card.dart:3'), isTrue);
    expect(isSafeLink('idea://open?file=/app/lib/card.dart&line=3'), isTrue);
    expect(isSafeLink('https://example.com/card.dart'), isTrue);
    expect(isSafeLink('/source/card.dart'), isTrue);

    expect(isSafeLink('javascript:void(0)'), isFalse);
    expect(isSafeLink(' JavaScript:void(0)'), isFalse);
    expect(isSafeLink('java\nscript:void(0)'), isFalse);
    expect(isSafeLink('data:text/html,x'), isFalse);
    expect(isSafeLink('vbscript:x'), isFalse);
  });
}
