import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

import '../core/snapshot.dart';
import '../protocol.dart';
import 'source_locator_stub.dart' if (dart.library.mirrors) 'source_locator_mirrors.dart';

/// Collects the [ComponentType]s seen during one render and classifies them.
class TypeRegistry {
  final List<ComponentType> types = [];
  final Map<Type, int> _indexByType = {};
  final Map<String, int> _indexById = {};
  final Map<String, String?> _fileByLibrary = {};

  /// Whether libraries and lines are available on this runtime.
  bool get hasLocations => canLocateTypes;

  /// Returns the index of [type] in [types], adding it on first sight.
  int indexOf(Type type) => _indexByType[type] ??= _register(type);

  /// The registered type for [type].
  ComponentType lookup(Type type) => types[indexOf(type)];

  int _register(Type type) {
    final location = locateType(type);
    final library = location.library;
    final info = ComponentType(name: location.name, library: library, line: location.line);
    // Generic instantiations such as Card<int> and Card<String> share a declaration.
    final existing = _indexById[info.id];
    if (existing != null) return existing;

    if (library == null) {
      info.origin = frameworkComponentNames.contains(info.name) || isHtmlHelperName(info.name)
          ? Origin.framework
          : Origin.unknown;
    } else {
      final uri = Uri.parse(library);
      info
        ..package = uri.isScheme('package') ? uri.pathSegments.first : null
        ..file = _fileFor(uri);
      info.origin = _classify(uri, info.file);
    }
    types.add(info);
    return _indexById[info.id] = types.length - 1;
  }

  Origin _classify(Uri library, String? file) {
    if (library.isScheme('dart')) return Origin.framework;
    if (library.isScheme('package')) {
      final package = library.pathSegments.first;
      if (package == 'jaspr' || package == 'jaspr_anatomy') return Origin.framework;
      // Hosted and git dependencies live in the pub cache; everything else is
      // source the developer can edit.
      if (file == null || file.contains('/.pub-cache/') || file.contains(r'\Pub\Cache\')) return Origin.package;
      final pubCache = _pubCache;
      if (pubCache != null && p.isWithin(pubCache, file)) return Origin.package;
    }
    return Origin.project;
  }

  /// The pub cache recorded by `dart pub get`, which PUB_CACHE can move.
  static final String? _pubCache = _readPubCache();

  static String? _readPubCache() {
    try {
      final config = Isolate.packageConfigSync;
      if (config == null || !config.isScheme('file')) return null;
      final json = jsonDecode(File.fromUri(config).readAsStringSync());
      if (json case {'pubCache': final String uri}) return p.fromUri(uri);
    } on Object {
      // Not readable on this runtime.
    }
    return null;
  }

  String? _fileFor(Uri library) => _fileByLibrary[library.toString()] ??= _resolveFile(library);

  static String? _resolveFile(Uri library) {
    try {
      if (library.isScheme('file')) return library.toFilePath();
      if (library.isScheme('package')) {
        final resolved = Isolate.resolvePackageUriSync(library);
        if (resolved != null && resolved.isScheme('file')) return resolved.toFilePath();
      }
    } on Object {
      // Not resolvable on this runtime.
    }
    return null;
  }
}

/// Whether [library] is where Jaspr declares its HTML helper components
/// (`div`, `span`, …).
bool isHtmlHelperLibrary(String library) => library.startsWith('package:jaspr/src/dom/html/');
