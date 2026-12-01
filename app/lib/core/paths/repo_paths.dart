import 'dart:io';

// Folders of the repo the app reads (all git-ignored but data/)
class RepoPaths {
  static const _marker = 'record_game.cmd';

  final Directory root;

  const RepoPaths(this.root);

  Directory get accounts => Directory(_join(['local', 'accounts']));
  Directory get captures => Directory(_join(['captures']));
  Directory get logs => Directory(_join(['local', 'logs']));
  Directory get settings => Directory(_join(['local', 'settings']));
  Directory get data => Directory(_join(['data']));

  // The DES key is one of its string literals
  File get gameStrings => File(_join(['il2cpp_out', 'tables', 'strings.tsv']));

  // Walks up from start (flutter run starts in app/)
  static RepoPaths? locate(Directory start) {
    for (Directory dir = start.absolute; ; dir = dir.parent) {
      final marker = File([dir.path, _marker].join(Platform.pathSeparator));
      if (marker.existsSync()) return RepoPaths(dir);
      if (dir.parent.path == dir.path) return null;
    }
  }

  String _join(List<String> parts) =>
      [root.path, ...parts].join(Platform.pathSeparator);
}
