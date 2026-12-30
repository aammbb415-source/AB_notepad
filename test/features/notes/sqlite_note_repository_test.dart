import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ab_notepad/features/notes/data/local/sqlite_note_repository.dart';
import 'package:ab_notepad/features/notes/domain/note.dart';

void main() {
  late Database database;
  late SqliteNoteRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await databaseFactory.openDatabase(inMemoryDatabasePath);
    await database.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0,
        deleted_at TEXT
      )
    ''');
    repository = SqliteNoteRepository(database);
  });

  tearDown(() => database.close());

  Note sampleNote(String id, {String title = 'Test note'}) {
    final now = DateTime.utc(2026, 1, 1);
    return Note(
      id: id,
      title: title,
      content: 'Sample content',
      createdAt: now,
      updatedAt: now,
    );
  }

  test('creates and reads a note', () async {
    await repository.create(sampleNote('1'));
    expect((await repository.getById('1'))?.title, 'Test note');
  });

  test('updates a note', () async {
    await repository.create(sampleNote('1'));
    final note = (await repository.getById('1'))!;
    await repository.update(note.copyWith(title: 'Updated'));
    expect((await repository.getById('1'))?.title, 'Updated');
  });

  test('searches title and content', () async {
    await repository.create(sampleNote('1', title: 'Flutter notes'));
    await repository.create(sampleNote('2', title: 'Shopping'));
    expect((await repository.search('Flutter')).map((n) => n.id), ['1']);
  });

  test('supports favorite and archive flags', () async {
    await repository.create(sampleNote('1'));
    await repository.setFavorite('1', true);
    await repository.setArchived('1', true);
    final note = (await repository.getById('1'))!;
    expect(note.isFavorite, isTrue);
    expect(note.isArchived, isTrue);
  });

  test('moves a note to trash and restores it', () async {
    await repository.create(sampleNote('1'));
    await repository.moveToTrash('1');
    expect(await repository.getAll(), isEmpty);
    expect((await repository.getById('1'))?.isDeleted, isTrue);
    await repository.restore('1');
    expect(await repository.getAll(), hasLength(1));
  });

  test('permanently deletes a note', () async {
    await repository.create(sampleNote('1'));
    await repository.permanentlyDelete('1');
    expect(await repository.getById('1'), isNull);
  });
}
