import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart' as mobile_sqlite;
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app/app.dart';
import 'features/notes/data/local/database_initializer.dart';
import 'features/notes/data/local/sqlite_note_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  late final DatabaseFactory factory;
  if (Platform.isWindows) {
    sqfliteFfiInit();
    factory = databaseFactoryFfi;
  } else if (Platform.isAndroid) {
    factory = mobile_sqlite.databaseFactory;
  } else {
    throw UnsupportedError('AB Notepad supports Windows and Android.');
  }
  final database = await DatabaseInitializer.open(factory);
  runApp(AbNotepadApp(notes: SqliteNoteRepository(database)));
}
