import 'note.dart';

abstract interface class NoteRepository {
  Future<void> create(Note note);
  Future<Note?> getById(String id);
  Future<List<Note>> getAll();
  Future<List<Note>> search(String query);
  Future<void> update(Note note);
  Future<void> moveToTrash(String id);
  Future<void> restore(String id);
  Future<void> permanentlyDelete(String id);
  Future<void> setFavorite(String id, bool value);
  Future<void> setArchived(String id, bool value);
  Future<int> countActive();
}
