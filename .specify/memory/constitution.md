<!--
SYNC IMPACT REPORT
==================
Version change: 2.0.0 → 2.0.1
Modified principles:
  - V. Vietnamese-First Design — Added form input rules:
      • Phone: Japanese 11-digit format, FilteringTextInputFormatter.digitsOnly, maxLength: 11
      • Email: multi-level domain regex ^[\w.+-]+@([\w-]+\.)+[a-zA-Z]{2,}$
      • Visa type: DropdownButtonFormField with fixed 5 options (Du học sinh, Kĩ sư,
        Thực tập sinh, Gino, Vĩnh trú) — no free-text input
      • Tab/keyboard UX rule: textInputAction.next + onFieldSubmitted on all TextFormFields
Added sections: N/A
Removed sections: N/A
Templates reviewed:
  ✅ .specify/templates/plan-template.md — no change needed
  ✅ .specify/templates/spec-template.md — no change needed
  ✅ .specify/templates/tasks-template.md — no change needed
Follow-up TODOs: None.
-->

# CLB App Constitution

## Core Principles

### I. Clean Architecture & Repository Pattern

Every feature MUST follow a strict 3-layer separation:

- **Model layer** (`*_model.dart`): Pure data classes with `fromFirestore()` / `toFirestore()`.
  No business logic, no UI imports.
- **Repository layer** (`*_repository.dart`): All Firestore reads and writes are encapsulated here.
  Screens and providers MUST NOT call Firestore directly.
- **Provider layer** (`*_provider.dart`): Riverpod providers expose reactive streams and commands
  derived from repositories. The UI layer consumes providers only.

**Rationale**: Enforcing this boundary makes each layer independently testable, prevents Firestore
coupling from spreading into UI code, and enables repository substitution (e.g., mocks, offline
cache) without touching screens.

### II. Firebase as Single Source of Truth

Firebase services — Firestore, Firebase Auth, and Firebase Cloud Messaging — are the authoritative
backend for the entire application.

- Firestore is the canonical database; local state is always derived from Firestore streams.
- Firebase Auth governs authentication; no custom session management is permitted.
- FCM via Cloud Functions delivers push notifications; no alternative messaging channel is used.
- Firebase project ID: `clb-app-334c2`. Configuration lives in `lib/firebase_options.dart`;
  Firestore security rules live in `firestore.rules`.

**Rationale**: A single backend removes synchronisation complexity. Cloud Functions
(`functions/index.js`) keep notification logic server-side and decoupled from the app binary.

### III. Riverpod-Driven State Management

All asynchronous and remote-sourced state MUST be managed via Flutter Riverpod 2.5.0.

- Use `ref.watch()` inside widgets to consume providers; NEVER use `setState` for data that
  originates from Firestore or Auth.
- Provider chains MUST be composable and named for their derivation
  (e.g., `sessionStream` → `filteredSessions` → `selectedDaySessions`).
- `StreamProvider` for Firestore real-time feeds; `FutureProvider` for one-shot reads;
  `StateProvider` / `StateNotifierProvider` for local UI state only.

**Rationale**: Riverpod's compile-time safety and automatic disposal prevent memory leaks and
widget-rebuild storms that arise from mixing `setState` with remote streams.

### IV. Role-Based Multi-Flow UX

Every screen MUST belong to exactly one of four user roles, enforced via Riverpod RBAC providers:

| Role | Firestore `users/{uid}.role` | Flow |
|---|---|---|
| Guest | `null` (unauthenticated) | `/guest/*` — read-only public |
| Thành viên | `'member_user'` | `/`, `/announcements`, `/groups/pick` — scoped to own club/groups |
| Huấn luyện viên | `'coach'` | `/`, `/announcements`, `/coach/*` — manage assigned club |
| Quản trị viên | `'admin'` | All routes — full CRUD across the system |

**RBAC provider contract** (`lib/features/auth/auth_provider.dart`):

- `userProfileProvider` — `StreamProvider<Map<String,dynamic>?>` reading `users/{uid}` from Firestore.
- `userRoleProvider` — derives `'admin' | 'coach' | 'member_user' | null` from the profile.
  Defaults to `'admin'` when the user is authenticated but has no Firestore user doc.
- `isAdminProvider`, `isCoachProvider`, `isMemberProvider`, `isGuestProvider` — convenience `Provider<bool>`.
- `currentUserClubIdProvider`, `currentUserRegionIdProvider` — scoping identifiers from the profile.

**Data scoping**: Models `SessionModel`, `AnnouncementModel`, `GroupModel`, `RegistrationModel`,
and `ClubMemberModel` carry `clubId`/`regionId` fields. Coach and member screens MUST filter by
`currentUserClubIdProvider` / `currentUserRegionIdProvider`; admin screens see all data.

**FAB visibility**: Floating action buttons for create/add actions MUST be shown only when
`isAdmin || isCoach` (not for member or guest).

GoRouter (`lib/core/router/app_router.dart`) MUST be the sole routing authority; no imperative
`Navigator.push()` calls that bypass the router graph are permitted.

**Rationale**: The 4-role model reflects real club operations (system admin → club coach → member → public).
Scoping by `clubId`/`regionId` enforces data isolation between clubs without complex Firestore rules.
Centralising role checks in Riverpod providers keeps screens free of auth logic.

### V. Vietnamese-First Design

All user-facing text, labels, error messages, and date/number formats MUST be in Vietnamese.

- Date formatting: `DateFormat('dd/MM/yyyy', 'vi_VN')` via the `intl` package (vi_VN locale).
- UI copy: Vietnamese strings inline; no external i18n layer needed for this single-locale app.
- Visual language: Material Design 3 with seed color `#1565C0` (Blue 700) governs all visual
  decisions. The 10-preset color palette defined in CLAUDE.md MUST be used for club/group colors.
- Semantic colors (paid/unpaid/warning/danger) MUST follow the palette specified in CLAUDE.md.
- Form layout: related short fields MUST be placed in a 2-column `Row` (each `Expanded`) with
  `SizedBox(width: 12)` gap and `crossAxisAlignment: CrossAxisAlignment.start`.
- Form keyboard UX: every `TextFormField` MUST declare `textInputAction: TextInputAction.next`
  and `onFieldSubmitted: (_) => FocusScope.of(context).nextFocus()` so Tab/Enter advances focus.
  The final field in a form uses `TextInputAction.done`.
- Phone number format: Japanese 11-digit (`^\d{11}$`). Use `maxLength: 11`, `counterText: ''`,
  and `FilteringTextInputFormatter.digitsOnly` to restrict input. Hint: `09012345678`.
- Email validation: use `^[\w.+-]+@([\w-]+\.)+[a-zA-Z]{2,}$` to support multi-level domains
  such as `vti.com.vn` and `co.jp`.
- Visa type: `DropdownButtonFormField<String>` with fixed options: Du học sinh, Kĩ sư,
  Thực tập sinh, Gino, Vĩnh trú. Do NOT use free-text input for visa type.

**Rationale**: The app serves Vietnamese martial arts clubs. Consistent locale and visual language
reduce cognitive load for club administrators and reduce ambiguity in date/currency display.
Two-column rows and Tab navigation reduce data-entry friction for administrators managing many
records at a time.

## Tech Stack & Dependency Constraints

The following versions are locked and MUST NOT be changed without an explicit constitution amendment:

| Concern | Library | Version |
|---|---|---|
| UI framework | Flutter (stable channel) | Dart 3.11.5+ |
| State management | flutter_riverpod | 2.5.0 |
| Navigation | go_router | 14.0.0 |
| Database | cloud_firestore | 5.0.0 |
| Authentication | firebase_auth | 5.0.0 |
| Push notifications | firebase_messaging | 15.0.0 |
| Calendar widget | table_calendar | 3.1.0 |
| Localization | intl | 0.19.0 |
| Local storage | shared_preferences | 2.3.0 |
| Cloud Functions runtime | Node.js | 20 |

Alternative state management (BLoC, GetX, Provider), routing (auto_route, Navigator 2 raw), or
Firebase alternatives (Supabase, REST-only) are NOT permitted without amending this constitution.

## Spec-Driven Development Workflow

All new features and significant changes MUST follow the Spec Kit workflow:

1. **Specify** (`/speckit-specify`): Capture the feature description in `specs/[###]/spec.md`
   with user stories, acceptance scenarios, and functional requirements.
2. **Clarify** (`/speckit-clarify`): Resolve ambiguities before planning begins.
3. **Plan** (`/speckit-plan`): Produce `plan.md` with architecture decisions, Constitution Check
   gate, and project structure. The Constitution Check MUST verify compliance with Principles I–V
   before implementation begins.
4. **Tasks** (`/speckit-tasks`): Break the plan into ordered, independently-testable tasks.
5. **Implement** (`/speckit-implement`): Execute tasks; each task committed atomically.

Feature branches MUST follow the naming convention `[###-feature-name]` (e.g., `001-fund-export`).
Direct commits to `main` are NOT permitted for feature work.

## Governance

This constitution supersedes all other practices, conventions, or informal agreements.

**Amendment procedure**:
1. Author proposes amendment via a feature branch with an updated `constitution.md`.
2. Version is bumped per semantic versioning (MAJOR/MINOR/PATCH as defined in the Sync Impact
   Report header).
3. All dependent templates (`.specify/templates/*.md`) MUST be reviewed and updated in the
   same commit that amends the constitution.
4. Amendment is ratified when merged to `main`.

**Versioning policy**:
- MAJOR: Removal or incompatible redefinition of an existing principle.
- MINOR: Addition of a new principle or section with materially new guidance.
- PATCH: Clarifications, wording improvements, or non-semantic refinements.

**Compliance review**: Every implementation plan (`plan.md`) MUST include a Constitution Check
section that explicitly verifies adherence to Principles I–V before Phase 0 research begins and
again after Phase 1 design is complete.

**Version**: 2.0.1 | **Ratified**: 2026-05-16 | **Last Amended**: 2026-05-16
