import 'package:material_ui/material_ui.dart';

import '../features/notes/domain/note_repository.dart';

class AbNotepadApp extends StatelessWidget {
  const AbNotepadApp({required NoteRepository notes, super.key})
      : _notes = notes;

  final NoteRepository _notes;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AB Notepad',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: FutureBuilder<int>(
            future: _notes.countActive(),
            builder: (context, snapshot) {
              final message = snapshot.hasError
                  ? 'Core initialization failed'
                  : snapshot.hasData
                      ? 'AB Notepad core is ready'
                      : 'Initializing AB Notepad…';
              return Text(message);
            },
          ),
        ),
      ),
    );
  }
}
