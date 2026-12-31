import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart' as mobile_sqlite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app/app.dart';
import 'features/notes/data/local/database_initializer.dart';
import 'features/notes/data/local/sqlite_note_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  } else if (Platform.isAndroid) {
    databaseFactory = mobile_sqlite.databaseFactory;
  } else {
    throw UnsupportedError(
      'AB Notepad currently supports Windows and Android.',
    );
  }

  final database = await DatabaseInitializer.open();
  final notes = SqliteNoteRepository(database);

  runApp(AbNotepadApp(notes: notes));
}
