import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Creates an element. A short name, because building the overlay's own DOM
/// by hand is most of what the views do.
T el<T extends web.HTMLElement>(
  String tag, {
  String? cls,
  String? text,
  String? title,
  Map<String, String>? attrs,
  List<web.Node>? children,
}) {
  final element = web.document.createElement(tag) as T;
  if (cls != null) element.className = cls;
  if (text != null) element.textContent = text;
  if (title != null) element.title = title;
  attrs?.forEach((name, value) => element.setAttribute(name, value));
  if (children != null) {
    for (final child in children) {
      element.appendChild(child);
    }
  }
  return element;
}

/// The script element with [id], or null. Other elements that carry the same
/// id are part of the page's content and are passed over, and so is a script
/// of another [type]. The last one wins, because the server appends its
/// scripts after the app's output.
web.HTMLScriptElement? scriptById(String id, {String? type}) {
  final scripts = web.document.querySelectorAll('script[id="$id"]');
  for (var i = scripts.length - 1; i >= 0; i--) {
    final script = scripts.item(i)!;
    if (!script.isA<web.HTMLScriptElement>()) continue;
    if (type == null || (script as web.HTMLScriptElement).type == type) return script as web.HTMLScriptElement;
  }
  return null;
}

/// Whether [href] is an address that opens something, not one that runs or
/// contains a document of its own.
bool isSafeLink(String href) {
  final String protocol;
  try {
    // The browser's own parser, so that both agree on what the scheme is.
    protocol = web.URL(href, web.document.baseURI).protocol;
  } on Object {
    return false;
  }
  return !const {'javascript:', 'data:', 'vbscript:'}.contains(protocol);
}

/// Listens for [type] on [target].
void on(
  web.EventTarget target,
  String type,
  void Function(web.Event event) handler, {
  bool capture = false,
  bool passive = false,
}) {
  target.addEventListener(type, handler.toJS, web.AddEventListenerOptions(capture: capture, passive: passive));
}

/// Removes every child of [element].
void clear(web.Element element) {
  var child = element.firstChild;
  while (child != null) {
    element.removeChild(child);
    child = element.firstChild;
  }
}

/// Runs [callback] before the next paint, at most once however often it is asked for.
class FrameTask {
  FrameTask(this.callback);

  final void Function() callback;
  bool _scheduled = false;

  void schedule() {
    if (_scheduled) return;
    _scheduled = true;
    web.window.requestAnimationFrame(
      ((num _) {
        _scheduled = false;
        callback();
      }).toJS,
    );
  }
}

String px(num value) => '${value.toStringAsFixed(1)}px';
