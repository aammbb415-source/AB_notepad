import 'package:material_ui/material_ui.dart';

import '../features/notes/domain/note.dart';
import '../features/notes/domain/note_repository.dart';

const bg = Color(0xFF111214);
const side = Color(0xFF17191C);
const surface = Color(0xFF1D2024);
const gold = Color(0xFFD9AD62);
const muted = Color(0xFF92979F);
const ink = Color(0xFFF2F0EB);

class AbNotepadApp extends StatelessWidget {
  const AbNotepadApp({required NoteRepository notes, super.key}) : repository = notes;
  final NoteRepository repository;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'AB Notepad',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: bg,
          colorScheme: const ColorScheme.dark(primary: gold, onPrimary: bg, surface: surface),
          fontFamily: 'Segoe UI',
        ),
        home: Workspace(repository: repository),
      );
}

enum NoteView { all, favorites, archived }

class Workspace extends StatefulWidget {
  const Workspace({required this.repository, super.key});
  final NoteRepository repository;

  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace> {
  final search = TextEditingController();
  final title = TextEditingController();
  final body = TextEditingController();
  List<Note> notes = [];
  Note? selected;
  NoteView view = NoteView.all;
  bool loading = true;
  bool saving = false;
  bool mobileEditorOpen = false;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    search.dispose();
    title.dispose();
    body.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    final result = await widget.repository.search(search.text);
    if (!mounted) return;
    setState(() {
      notes = switch (view) {
        NoteView.all => result.where((n) => !n.isArchived).toList(),
        NoteView.favorites => result.where((n) => n.isFavorite && !n.isArchived).toList(),
        NoteView.archived => result.where((n) => n.isArchived).toList(),
      };
      loading = false;
      if (selected != null) {
        final match = notes.where((n) => n.id == selected!.id);
        if (match.isEmpty) {
          selected = null;
          title.clear();
          body.clear();
        } else {
          selected = match.first;
        }
      }
    });
  }

  void choose(Note note) {
    setState(() {
      selected = note;
      mobileEditorOpen = true;
      title.text = note.title;
      body.text = note.content;
    });
  }

  Future<void> createNote() async {
    final now = DateTime.now().toUtc();
    final note = Note(
      id: now.microsecondsSinceEpoch.toString(),
      title: '',
      content: '',
      createdAt: now,
      updatedAt: now,
    );
    await widget.repository.create(note);
    if (!mounted) return;
    setState(() {
      view = NoteView.all;
      selected = note;
      mobileEditorOpen = true;
      title.clear();
      body.clear();
    });
    await refresh();
    if (mounted) choose(note);
  }

  Future<void> save() async {
    final note = selected;
    if (note == null || saving) return;
    setState(() => saving = true);
    final updated = note.copyWith(
      title: title.text.trim(),
      content: body.text,
      updatedAt: DateTime.now().toUtc(),
    );
    await widget.repository.update(updated);
    if (!mounted) return;
    setState(() {
      selected = updated;
      saving = false;
    });
    await refresh();
  }

  Future<void> favorite() async {
    final note = selected;
    if (note == null) return;
    await widget.repository.setFavorite(note.id, !note.isFavorite);
    await refresh();
  }

  Future<void> archive() async {
    final note = selected;
    if (note == null) return;
    await widget.repository.setArchived(note.id, !note.isArchived);
    await refresh();
  }

  Future<void> trash() async {
    final note = selected;
    if (note == null) return;
    await widget.repository.moveToTrash(note.id);
    await refresh();
  }

  String dateLabel(DateTime value) {
    final d = value.toLocal();
    return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 720) return mobileWorkspace();
          return Scaffold(
            body: SafeArea(
              child: Row(children: [
                sidebar(),
                const VerticalDivider(width: 1, color: Color(0xFF292C30)),
                SizedBox(width: 320, child: noteList()),
                const VerticalDivider(width: 1, color: Color(0xFF292C30)),
                Expanded(child: editor()),
              ]),
            ),
          );
        },
      );

  Widget mobileWorkspace() => Scaffold(
        body: SafeArea(
          child: Column(children: [
            if (mobileEditorOpen)
              Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: const BoxDecoration(
                  color: side,
                  border: Border(bottom: BorderSide(color: Color(0xFF292C30))),
                ),
                child: Row(children: [
                  IconButton(
                    tooltip: 'Back to notes',
                    onPressed: () => setState(() => mobileEditorOpen = false),
                    icon: const Icon(Icons.arrow_back_rounded, color: ink),
                  ),
                  const SizedBox(width: 4),
                  const Text('AB NOTEPAD', style: TextStyle(
                    color: ink, fontWeight: FontWeight.w800, letterSpacing: 1.1,
                  )),
                ]),
              ),
            Expanded(child: mobileEditorOpen ? editor(compact: true) : noteList()),
            if (!mobileEditorOpen)
              Container(
                height: 62,
                decoration: const BoxDecoration(
                  color: side,
                  border: Border(top: BorderSide(color: Color(0xFF292C30))),
                ),
                child: Row(children: [
                  mobileNavItem(Icons.notes_rounded, 'Notes', NoteView.all),
                  mobileNavItem(Icons.star_outline_rounded, 'Favorites', NoteView.favorites),
                  mobileNavItem(Icons.archive_outlined, 'Archived', NoteView.archived),
                ]),
              ),
          ]),
        ),
      );

  Widget mobileNavItem(IconData icon, String label, NoteView target) {
    final active = view == target;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => view = target);
          refresh();
        },
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 20, color: active ? gold : muted),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(
            color: active ? gold : muted, fontSize: 10,
          )),
        ]),
      ),
    );
  }

  Widget sidebar() => Container(
        width: 220,
        color: side,
        padding: const EdgeInsets.fromLTRB(18, 24, 14, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.edit_note_rounded, color: bg, size: 24),
            ),
            const SizedBox(width: 10),
            const Text('AB NOTEPAD', style: TextStyle(color: ink, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
          ]),
          const SizedBox(height: 38),
          const Padding(
            padding: EdgeInsets.only(left: 10, bottom: 10),
            child: Text('LIBRARY', style: TextStyle(color: muted, fontSize: 10, letterSpacing: 1.5)),
          ),
          nav(Icons.notes_rounded, 'All notes', NoteView.all),
          nav(Icons.star_outline_rounded, 'Favorites', NoteView.favorites),
          nav(Icons.archive_outlined, 'Archived', NoteView.archived),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(12)),
            child: const Row(children: [
              Icon(Icons.lock_outline_rounded, color: gold, size: 16),
              SizedBox(width: 8),
              Text('Stored on this device', style: TextStyle(color: muted, fontSize: 10)),
            ]),
          ),
          const SizedBox(height: 12),
          const Text('AB Notepad  •  0.1.0', style: TextStyle(color: Color(0xFF666B72), fontSize: 10)),
        ]),
      );

  Widget nav(IconData icon, String label, NoteView target) {
    final active = view == target;
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () {
          setState(() => view = target);
          refresh();
        },
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF30291F) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(children: [
            Icon(icon, size: 18, color: active ? gold : muted),
            const SizedBox(width: 11),
            Text(label, style: TextStyle(color: active ? ink : muted, fontSize: 12)),
          ]),
        ),
      ),
    );
  }

  Widget noteList() {
    final heading = switch (view) {
      NoteView.all => 'All notes',
      NoteView.favorites => 'Favorites',
      NoteView.archived => 'Archived',
    };
    return Container(
      color: const Color(0xFF141619),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(heading, style: const TextStyle(color: ink, fontSize: 19, fontWeight: FontWeight.w700))),
          IconButton(tooltip: 'New note', onPressed: createNote, icon: const Icon(Icons.add, color: gold)),
        ]),
        const SizedBox(height: 14),
        TextField(
          controller: search,
          onChanged: (_) => refresh(),
          style: const TextStyle(color: ink, fontSize: 12),
          decoration: InputDecoration(
            hintText: 'Search notes...',
            hintStyle: const TextStyle(color: muted, fontSize: 12),
            prefixIcon: const Icon(Icons.search, color: muted, size: 18),
            filled: true,
            fillColor: surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator(color: gold))
              : notes.isEmpty
                  ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.sticky_note_2_outlined, color: muted, size: 30),
                      const SizedBox(height: 10),
                      const Text('Nothing here yet', style: TextStyle(color: muted, fontSize: 12)),
                      TextButton.icon(onPressed: createNote, icon: const Icon(Icons.add), label: const Text('Create a note')),
                    ]))
                  : ListView.separated(
                      itemCount: notes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 7),
                      itemBuilder: (_, i) => noteTile(notes[i]),
                    ),
        ),
        Text('${notes.length} notes', style: const TextStyle(color: muted, fontSize: 10)),
      ]),
    );
  }

  Widget noteTile(Note note) {
    final active = selected?.id == note.id;
    final label = note.title.trim().isEmpty ? 'Untitled note' : note.title;
    final preview = note.content.replaceAll(RegExp(r'\s+'), ' ').trim();
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: () => choose(note),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF29251F) : surface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: active ? const Color(0x665E4829) : Colors.transparent),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w600))),
            if (note.isFavorite) const Icon(Icons.star_rounded, color: gold, size: 14),
          ]),
          const SizedBox(height: 6),
          Text(preview.isEmpty ? 'No additional text' : preview, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 10, height: 1.4)),
          const SizedBox(height: 9),
          Text(dateLabel(note.updatedAt), style: const TextStyle(color: Color(0xFF747A82), fontSize: 9)),
        ]),
      ),
    );
  }

  Widget editor({bool compact = false}) {
    final note = selected;
    if (note == null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.edit_note_rounded, size: 55, color: Colors.white.withValues(alpha: 0.12)),
        const SizedBox(height: 12),
        const Text('Select a note to start writing', style: TextStyle(color: muted, fontSize: 13)),
        const SizedBox(height: 14),
        FilledButton.icon(onPressed: createNote, icon: const Icon(Icons.add), label: const Text('New note')),
      ]));
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(compact ? 16 : 40, compact ? 12 : 25, compact ? 16 : 40, compact ? 12 : 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (compact)
          Row(children: [
            const Icon(Icons.description_outlined, color: gold, size: 17),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('NOTE EDITOR', overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: muted, fontSize: 10, letterSpacing: 1.5)),
            ),
            IconButton(
              tooltip: 'Favorite',
              visualDensity: VisualDensity.compact,
              onPressed: favorite,
              icon: Icon(note.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: note.isFavorite ? gold : muted),
            ),
            PopupMenuButton<String>(
              tooltip: 'More actions',
              onSelected: (value) {
                if (value == 'archive') archive();
                if (value == 'trash') trash();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'archive', child: Text('Archive')),
                PopupMenuItem(value: 'trash', child: Text('Move to trash')),
              ],
              icon: const Icon(Icons.more_vert, color: muted),
            ),
            const SizedBox(width: 2),
            FilledButton(
              onPressed: saving ? null : save,
              child: Text(saving ? 'Saving' : 'Save'),
            ),
          ])
        else
          Row(children: [
            const Icon(Icons.description_outlined, color: gold, size: 17),
            const SizedBox(width: 8),
            const Text('NOTE EDITOR',
                style: TextStyle(color: muted, fontSize: 10, letterSpacing: 1.5)),
            const Spacer(),
            IconButton(tooltip: 'Favorite', onPressed: favorite,
                icon: Icon(note.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: note.isFavorite ? gold : muted)),
            IconButton(tooltip: 'Archive', onPressed: archive,
                icon: const Icon(Icons.archive_outlined, color: muted, size: 19)),
            IconButton(tooltip: 'Move to trash', onPressed: trash,
                icon: const Icon(Icons.delete_outline_rounded, color: muted, size: 19)),
            const SizedBox(width: 8),
            FilledButton.icon(onPressed: saving ? null : save,
                icon: const Icon(Icons.check, size: 16),
                label: Text(saving ? 'Saving' : 'Save')),
          ]),
        SizedBox(height: compact ? 18 : 34),
        TextField(
          controller: title,
          minLines: 1,
          maxLines: 2,
          style: TextStyle(color: ink, fontSize: compact ? 25 : 29, fontWeight: FontWeight.w700),
          decoration: const InputDecoration(hintText: 'Untitled note', hintStyle: TextStyle(color: Color(0xFF555B62)), border: InputBorder.none, contentPadding: EdgeInsets.zero),
        ),
        const SizedBox(height: 10),
        Text('LAST UPDATED  ${dateLabel(note.updatedAt)}', style: const TextStyle(color: Color(0xFF747A82), fontSize: 9, letterSpacing: 1.1)),
        const SizedBox(height: 22),
        Container(height: 1, color: Colors.white.withValues(alpha: 0.07)),
        const SizedBox(height: 18),
        Expanded(child: TextField(
          controller: body,
          expands: true,
          maxLines: null,
          minLines: null,
          keyboardType: TextInputType.multiline,
          textAlignVertical: TextAlignVertical.top,
          style: const TextStyle(color: Color(0xFFD0D0CD), fontSize: 14, height: 1.8),
          decoration: const InputDecoration(hintText: 'Start writing your thoughts...', hintStyle: TextStyle(color: Color(0xFF555B62)), border: InputBorder.none, contentPadding: EdgeInsets.zero),
        )),
        const Row(children: [
          Icon(Icons.lock_outline, color: Color(0xFF666B72), size: 14),
          SizedBox(width: 7),
          Expanded(
            child: Text(
              'Your notes are stored locally on this device',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Color(0xFF666B72), fontSize: 10),
            ),
          ),
        ]),
      ]),
    );
  }
}
