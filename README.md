# TaskFlow Mini

**Plan clearly. Work smarter.**

TaskFlow Mini is a local-first Flutter task-management app built around a
**Projects → Tasks → Subtasks** hierarchy. It demonstrates a clean,
feature-first architecture with BLoC state management, a repository
abstraction backed by Hive, deterministic search/filtering, and complete
loading / empty / error states throughout the UI.

There is no backend and no authentication — this is a take-home-style
demo app. All data lives on-device in Hive, and every repository call
simulates network latency with `Future.delayed` so the UI behaves like a
real, asynchronous client.

---

## Features

- **Project management** — create, edit, and archive projects; see live
  task-completion progress per project.
- **Task & subtask management** — full CRUD for tasks and their
  subtasks, grouped into Task Information / Planning / Assignment when
  creating or editing.
- **Staff assignment** — assign multiple staff members to a task; a
  fixed, seeded staff directory (no real auth) powers a simple
  admin/staff role switch in Settings.
- **Search & filters** — case-insensitive search across title,
  description, and labels, combined with status/priority/assignee
  filters. Filtering is deterministic and always recomputed from the
  full task list.
- **Status reports** — six metric tiles, an accessible donut chart of
  tasks by status, and an "open tasks by assignee" table, all computed
  live from current task data.
- **Local persistence** — Hive-backed storage for projects, tasks,
  subtasks, staff, and app settings (theme, current user).
- **Light & dark themes** — Material 3, with System/Light/Dark selection
  persisted locally.
- **Loading, empty & error states** — every data-driven screen shows a
  skeleton while loading, a helpful empty state, or a retryable error
  state — never a bare spinner.

---

## How to run

This repository ships the app's `lib/`, `test/`, and `pubspec.yaml`. Flutter's
platform scaffolding (`android/`, `ios/`, `web/`, etc.) is intentionally not
included, so generate it once with `flutter create .` before your first run:

```bash
git clone <repository-url>
cd taskflow_mini
flutter create .        # generates android/ios/web/etc. platform folders
flutter pub get
flutter run
```

Built and verified against:

- Flutter (latest stable channel)
- Dart >=3.4.0 <4.0.0

No API keys, backend, or environment configuration is required — the app
is fully self-contained.

---

## Architecture overview

```text
UI (features/*)  →  BLoC / Cubit  →  Repository Interface (domain/)  →  Hive Repository (data/)  →  Local Database (Hive)
```

- **`domain/`** — pure Dart entities (`Project`, `TaskItem`, `Subtask`,
  `Staff`, `ProjectReport`) and repository *interfaces* only. No
  Flutter or Hive imports.
- **`data/`** — Hive-backed implementations of those interfaces
  (`HiveProjectRepository`, `HiveTaskRepository`, `LocalReportRepository`,
  `HiveStaffRepository`), plus `HiveService` (box lifecycle) and
  `SeedData` (first-run fixtures).
- **`features/`** — one folder per screen area (`projects`, `tasks`,
  `reports`, `settings`, `splash`), each with its own `bloc/` (or
  `cubit/`), `pages/`, and `widgets/`. BLoCs depend only on the domain
  repository interfaces, injected through their constructors.
- **`core/`** — cross-cutting constants, error types, extensions, and
  reusable widgets (`StatusBadge`, `PriorityBadge`, `EmptyState`,
  `ErrorState`, `SkeletonCard`, `ConfirmationDialog`, etc.) shared across
  features.
- **`app/`** — the composition root: `TaskFlowApp` wires repositories
  and BLoCs via `RepositoryProvider`/`MultiBlocProvider`, `router.dart`
  configures `go_router`, and `theme/` holds the Material 3 theme
  definitions and `ThemeCubit`.

Every repository method simulates network latency
(`Future.delayed(const Duration(milliseconds: 650))`) so loading states
are always visible and realistic, even though the "backend" is local.

---

## Key packages

| Package | Why it's used |
|---|---|
| `flutter_bloc` | State management for every feature, plus `ThemeCubit` and `CurrentUserCubit`. |
| `equatable` | Value equality for entities, BLoC events, and states without boilerplate. |
| `go_router` | Declarative routing, deep linking, and a `StatefulShellRoute` for the bottom navigation bar. |
| `hive` / `hive_flutter` | Fast, dependency-free local persistence with no code generation required. |
| `uuid` | Generates ids for new projects, tasks, and subtasks. |
| `intl` | Consistent date formatting across the UI. |
| `bloc_test` / `mocktail` | BLoC testing and repository mocking. |
| `flutter_lints` | Baseline static analysis rules. |

---

## Data and network simulation

Hive provides on-device persistence for every entity (stored as plain
maps, keyed by id — no `build_runner` codegen). Every repository method
awaits a `Future.delayed` of 500–800ms before returning, standing in for
a real network round-trip so loading indicators, pull-to-refresh, and
skeleton states all behave the way they would against a live API.

## Permissions

There is no real authentication. Settings includes a **current user**
selector backed by five fixed, seeded staff records (one admin,
Mohammed Hameen, and four staff members). Switching the selected user
changes what the UI allows:

- **Admin** — full CRUD on projects, tasks, and subtasks; can assign or
  unassign staff.
- **Staff** — can view everything, and can update the status/time-spent
  of tasks and subtasks, but cannot create/edit/delete projects, tasks,
  or subtasks.

## Testing

```bash
flutter test
flutter analyze
```

The test suite covers:

- Report calculations (completion %, overdue detection, tasks-by-status,
  open-tasks-by-assignee) as pure functions.
- The task filter engine (search, status/priority/assignee filters,
  combined AND/OR logic, clearing filters, and the "always filter from
  `allTasks`" guarantee).
- `HiveProjectRepository` and `HiveTaskRepository` against a real,
  temp-directory-backed Hive instance (create/read/update/archive/
  delete, cascading subtask deletion, assignee de-duplication).
- `ProjectBloc` and `TaskBloc` state transitions (loading → success /
  empty / failure, create, archive, status change, time-spent change,
  filter application) using `bloc_test`.
- `Staff`/`StaffRole` admin-vs-staff permission primitives.
- Widget tests for the empty state, search field, theme selector, and
  report metric tile.

## Decisions and trade-offs

- **Hive over a generated database** was chosen for fast, dependency-light
  local persistence with zero `build_runner` codegen — entities serialize
  to plain maps via hand-written `toMap`/`fromMap`.
- **No authentication or server backend** was added; it was explicitly
  out of scope. A `StaffRepository` plus a `CurrentUserCubit` demo
  selector stand in for real auth.
- **Fixed, seeded staff data** demonstrates assignment and permission
  behaviour without needing a user-management system.
- **Repository interfaces live in `domain/`**, independent of Hive, so
  the Hive implementations could be swapped for real API-backed
  repositories later without touching any BLoC or UI code.
- **Reports are always computed on demand** from current task data
  (`LocalReportRepository.computeReport`) rather than stored separately,
  so a report can never drift out of sync with the underlying tasks.

## Known limitations

- Data is device-local only; nothing is backed up or synced.
- There is no real authentication — the current-user selector is for
  demonstration only.
- No real-time collaboration or multi-device sync.
- No server backup or export beyond what's visible in-app.

## Future improvements

- REST API integration behind the existing repository interfaces.
- Real authentication and per-user data isolation.
- Push notifications for due/overdue tasks.
- Real-time collaboration across devices.
- File attachments on tasks.
- Pagination for large task lists.
- Advanced analytics (burndown charts, velocity trends).
- Offline-first synchronization with conflict resolution.

## Screenshots

_Add screenshots here after running the app:_

- Light-mode Projects screen
- Dark-mode Tasks screen
- Project Report screen

## Optional APK

Once platform folders are generated (`flutter create .`), a release APK
can be built with:

```bash
flutter build apk --release
```

The resulting APK will be at
`build/app/outputs/flutter-apk/app-release.apk`.