import 'dart:io';

import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'core/paths/repo_paths.dart';
import 'core/tables/game_tables.dart';

Future<void> main() async {
  final start = Directory.current;
  final paths = RepoPaths.locate(start) ?? RepoPaths(start);
  configureDependencies(paths, await GameTables.load(paths.data));
  runApp(const App());
}
