import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ab_notepad/app/app.dart';
import 'package:ab_notepad/features/notes/domain/note.dart';
import 'package:ab_notepad/features/notes/domain/note_repository.dart';

class MemoryNoteRepository implements NoteRepository {
  final Map<String, Note> notes = {};

  @override
  Future<void> create(Note note) async => notes[note.id] = note;

  @override
  Future<Note?> getById(String id) async => notes[id];

  @override
  Future<List<Note>> getAll() async => notes.values.where((n) => !n.isDeleted).toList();

  @override
  Future<List<Note>> search(String query) async {
    final q = query.toLowerCase().trim();
    return notes.values.where((note) {
      if (note.isDeleted) return false;
      if (q.isEmpty) return true;
      return note.title.toLowerCase().contains(q) ||
          note.content.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Future<void> update(Note note) async => notes[note.id] = note;

  @override
  Future<void> moveToTrash(String id) async {
    final note = notes[id];
    if (note != null) {
      notes[id] = note.copyWith(deletedAt: DateTime.now().toUtc());
    }
  }

  @override
  Future<void> restore(String id) async {
    final note = notes[id];
    if (note != null) notes[id] = note.copyWith(clearDeletedAt: true);
  }

  @override
  Future<void> permanentlyDelete(String id) async => notes.remove(id);

  @override
  Future<void> setFavorite(String id, bool value) async {
    final note = notes[id];
    if (note != null) notes[id] = note.copyWith(isFavorite: value);
  }

  @override
  Future<void> setArchived(String id, bool value) async {
    final note = notes[id];
    if (note != null) notes[id] = note.copyWith(isArchived: value);
  }

  @override
  Future<int> countActive() async => notes.values.where((n) => !n.isDeleted).length;
}

void main() {
  late MemoryNoteRepository repository;

  setUp(() {
    repository = MemoryNoteRepository();
  });

  Future<void> pumpMobileWorkspace(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: Workspace(repository: repository),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('mobile layout renders without overflow', (tester) async {
    await pumpMobileWorkspace(tester);

    expect(find.text('All notes'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Archived'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('creates and saves a note on mobile', (tester) async {
    await pumpMobileWorkspace(tester);

    await tester.tap(find.text('Create a note'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Back to notes'), findsOneWidget);
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), 'Mobile test');
    await tester.enterText(fields.at(1), 'Saved from Android layout');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.notes.values.single.title, 'Mobile test');
    expect(repository.notes.values.single.content, 'Saved from Android layout');
    expect(tester.takeException(), isNull);
  });

  testWidgets('favorite action appears in the mobile favorites list', (tester) async {
    await pumpMobileWorkspace(tester);

    await tester.tap(find.text('Create a note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Favorite mobile note');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Favorite'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back to notes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favorites').last);
    await tester.pumpAndSettle();

    expect(find.text('Favorite mobile note'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
