import '../domain/note.dart';
import '../domain/note_repository.dart';

class NoteService {
  const NoteService(this._repository);

  final NoteRepository _repository;

  Future<Note> createNote({String title = '', String content = ''}) async {
    final now = DateTime.now().toUtc();
    final note = Note(
      id: now.microsecondsSinceEpoch.toString(),
      title: title,
      content: content,
      createdAt: now,
      updatedAt: now,
    );
    await _repository.create(note);
    return note;
  }

  Future<void> editNote(Note note, {String? title, String? content}) {
    return _repository.update(
      note.copyWith(
        title: title,
        content: content,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<List<Note>> search(String query) => _repository.search(query);

  Future<void> favorite(String id, bool value) =>
      _repository.setFavorite(id, value);

  Future<void> archive(String id, bool value) =>
      _repository.setArchived(id, value);

  Future<void> trash(String id) => _repository.moveToTrash(id);

  Future<void> restore(String id) => _repository.restore(id);

  Future<int> countActiveNotes() => _repository.countActive();
}
