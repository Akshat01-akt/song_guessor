# SongGuessor — AI Agent Development Guidelines

## 1. Project Purpose

SongGuessor is a Flutter music guessing game with a FastAPI backend.

The application supports:

- Random quizzes
- Artist quizzes
- Genre quizzes
- Playlist quizzes
- Custom quizzes
- Daily challenges
- Leaderboards
- Future multiplayer

---

# 2. General Agent Rules

Before making changes:

1. Read `PRD.md`.
2. Read `ARCHITECTURE.md`.
3. Inspect the existing implementation.
4. Understand the affected feature.
5. Do not rewrite working code unnecessarily.
6. Follow the existing architecture.
7. Keep changes focused.
8. Run relevant tests after changes.

Never introduce a new architecture without a clear reason.

---

# 3. Flutter Rules

Use:

- Flutter
- Dart
- Riverpod
- go_router
- Dio
- Freezed
- json_serializable
- just_audio

Follow feature-based Clean Architecture.

Do not place business logic directly inside widgets.

Bad:

```dart
onPressed: () {
  // API call
  // score calculation
  // database logic
}
```
