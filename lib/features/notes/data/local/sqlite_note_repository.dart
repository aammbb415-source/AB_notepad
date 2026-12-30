import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../domain/note.dart';
import '../../domain/note_repository.dart';

class SqliteNoteRepository implements NoteRepository {
  const SqliteNoteRepository(this._database);

  final Database _database;

  Map<String, Object?> _toRow(Note note) => {
        'id': note.id,
        'title': note.title,
        'content': note.content,
        'created_at': note.createdAt.toIso8601String(),
        'updated_at': note.updatedAt.toIso8601String(),
        'is_favorite': note.isFavorite ? 1 : 0,
        'is_archived': note.isArchived ? 1 : 0,
        'deleted_at': note.deletedAt?.toIso8601String(),
      };

  Note _fromRow(Map<String, Object?> row) => Note(
        id: row['id']! as String,
        title: row['title']! as String,
        content: row['content']! as String,
        createdAt: DateTime.parse(row['created_at']! as String),
        updatedAt: DateTime.parse(row['updated_at']! as String),
        isFavorite: (row['is_favorite']! as int) == 1,
        isArchived: (row['is_archived']! as int) == 1,
        deletedAt: row['deleted_at'] == null
            ? null
            : DateTime.parse(row['deleted_at']! as String),
      );

  @override
  Future<void> create(Note note) async {
    await _database.insert('notes', _toRow(note));
  }

  @override
  Future<Note?> getById(String id) async {
    final rows = await _database.query(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  @override
  Future<List<Note>> getAll() async {
    final rows = await _database.query(
      'notes',
      where: 'deleted_at IS NULL',
      orderBy: 'updated_at DESC',
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<List<Note>> search(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return getAll();

    final rows = await _database.query(
      'notes',
      where: 'deleted_at IS NULL AND (title LIKE ? OR content LIKE ?)',
      whereArgs: ['%$normalized%', '%$normalized%'],
      orderBy: 'updated_at DESC',
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<void> update(Note note) async {
    final changed = await _database.update(
      'notes',
      _toRow(note),
      where: 'id = ?',
      whereArgs: [note.id],
    );
    if (changed == 0) {
      throw StateError('Cannot update missing note: ' + note.id);
    }
  }

  @override
  Future<void> moveToTrash(String id) async {
    await _database.update(
      'notes',
      {'deleted_at': DateTime.now().toUtc().toIso8601String()},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
  }

  @override
  Future<void> restore(String id) async {
    await _database.update(
      'notes',
      {'deleted_at': null},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> permanentlyDelete(String id) async {
    await _database.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> setFavorite(String id, bool value) async {
    await _database.update(
      'notes',
      {'is_favorite': value ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> setArchived(String id, bool value) async {
    await _database.update(
      'notes',
      {'is_archived': value ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<int> countActive() async {
    final result = await _database.rawQuery(
      'SELECT COUNT(*) AS count FROM notes WHERE deleted_at IS NULL',
    );
    return result.single['count']! as int;
  }
}
