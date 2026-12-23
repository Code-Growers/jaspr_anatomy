// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/client.dart';

import 'package:jaspr_anatomy_example/components/counter.dart'
    deferred as _counter;
import 'package:jaspr_anatomy_example/components/theme_toggle.dart'
    deferred as _theme_toggle;

/// Default [ClientOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.client.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultClientOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ClientOptions get defaultClientOptions => ClientOptions(clients: _$clients);

// A top-level function, so hot reload picks up added or removed clients.
Map<String, ClientLoader> _$clients() => {
  'counter': ClientLoader(
    (p) => _counter.Counter(label: p.get<String>('label')),
    loader: _counter.loadLibrary,
    libraryId: kDebugMode
        ? 'package:jaspr_anatomy_example/components/counter.dart'
        : null,
  ),
  'theme_toggle': ClientLoader(
    (p) => _theme_toggle.ThemeToggle(),
    loader: _theme_toggle.loadLibrary,
    libraryId: kDebugMode
        ? 'package:jaspr_anatomy_example/components/theme_toggle.dart'
        : null,
  ),
};
