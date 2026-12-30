# Core architecture

AB Notepad uses a modular monolith. It is one desktop application and one deployable unit; feature modules are separated internally without service-to-service networking.

## Current dependency direction

```text
Presentation / app bootstrap
          |
          v
Application services
          |
          v
Domain contracts and entities
          ^
          |
Data adapters (SQLite)
```

The domain layer does not depend on Flutter widgets or SQLite. The application layer coordinates use cases through repository contracts. The data layer implements those contracts with SQLite.

## Note module

- Domain: `Note`, `NoteRepository`.
- Application: `NoteService`.
- Data: `DatabaseInitializer`, `SqliteNoteRepository`.

## Persistence model

The notes table stores stable IDs, title, content, UTC creation/update timestamps, favorite and archive flags, and an optional deletion timestamp. Trash is soft deletion; permanent deletion is a separate operation.

## Current scope

This milestone validates the core and data layer. The temporary app shell is only a database/bootstrap smoke test. The approved full interface is intentionally not implemented yet.
