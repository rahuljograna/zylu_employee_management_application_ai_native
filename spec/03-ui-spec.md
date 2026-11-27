# UI Specification — Flutter Employee Directory

## 1. Design language

- Material 3, seeded from Zylu brand green `#0E7A4A`.
- Light and dark themes follow the system setting.
- Type: system default (Roboto on Android, SF on iOS/macOS).
- Spacing scale: 4 / 8 / 12 / 16 / 24 / 32.
- Corner radius: 16 for cards, 12 for inputs/chips, 999 for badges.

## 2. Screen map

```
EmployeeDirectoryScreen (home)
├── AppBar: "Zylu People", refresh action
├── StatsRow: Total · Active · 5+ years
├── SearchField
├── FilterBar: All / Active / Inactive / 5+ yrs chips + Department dropdown
├── EmployeeList
│   └── EmployeeCard → EmployeeDetailSheet (view / edit / delete)
└── FAB "+" → EmployeeFormScreen (create)

EmployeeFormScreen
├── Create or Edit mode (title reflects mode)
├── Fields: first, last, email, phone, department, designation, joined date, status
└── Save / Cancel
```

## 3. Employee card anatomy

| Element        | Content                                                         |
| -------------- | --------------------------------------------------------------- |
| Avatar         | Initials on coloured circle (deterministic colour per employee) |
| Name           | `full_name`, semibold                                           |
| Subtitle       | `designation` · `department`                                    |
| Meta row       | `employee_code` · "X.Y yrs" · joined date                       |
| Status pill    | `Active` (green) / `Inactive` (grey)                            |
| Tenure badge   | "5+ years" only when highlighted                                |
| Overflow menu  | View, Edit, Delete                                              |

### Highlight treatment (must)

When `is_highlighted == true` the card is unmistakably green:

- background `#E8F5EC` (light) / `#12301F` (dark)
- 1.5 px border `#2E7D32`
- leading avatar ring in green
- a "5+ years" badge with a star icon, dark-green text
- left accent bar 4 px, `#2E7D32`

Non-highlighted cards use the neutral surface colour and outline variant.
Inactive cards are rendered at 70 % opacity with a grey status pill.

**The client must not recompute the rule** — it renders `is_highlighted` from the API.
`Employee.isHighlighted` is parsed from JSON only; a widget test locks this in.

## 4. States

| State        | UI                                                                 |
| ------------ | ------------------------------------------------------------------ |
| Loading      | Skeleton list of placeholder cards + linear indicator              |
| Loaded       | Stats, filters, list                                               |
| Empty (none) | Illustration icon, "No employees yet", "Add employee" CTA          |
| Empty (filter) | "No matches", "Clear filters" button                             |
| Error        | Error icon, message, "Retry" button                                |
| Saving       | Button shows spinner and is disabled; form fields read-only        |

## 5. Interactions

- Pull-to-refresh reloads the list from the API.
- Search is applied instantly to the already-loaded set (no network round trip) and
  matches name, email, code, department, and designation. The API exposes the same
  `search` filter for other clients.
- Filter chips are single-select: All, Active, Inactive, 5+ yrs. Department dropdown is additive and resets with "All departments".
- Tapping a card opens a modal bottom sheet with full details and Edit/Delete actions.
- Delete requires a confirmation dialog and shows a SnackBar on success/failure.
- Form validates required fields, email format, and that `joined_on` is not in the future; server-side 422 errors are mapped back onto fields.
- Keyboard: `enter` submits the form on web/desktop.
- Accessibility: cards expose a semantic label including "long-serving employee" when highlighted; contrast meets WCAG AA.

## 6. Responsive rules

| Width       | Layout                                                        |
| ----------- | ------------------------------------------------------------- |
| < 600       | Single column, stats as 3 compact tiles                        |
| 600–1024    | Single column, max content width 720                           |
| > 1024      | Multi-column card grid (cards capped at 540 px), content 1100  |

## 7. API configuration

Base URL resolved in this order:

1. `--dart-define=API_BASE_URL=...` (recommended)
2. Platform default: `http://127.0.0.1:8000/api/v1`

Android emulator users pass `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1`.

## 8. Testability

- `EmployeeRepository` is an interface; the UI depends on it, so widget tests inject a fake.
- `EmployeeController` (ChangeNotifier) holds load state, filters, and CRUD calls.
- Widget tests cover: highlighted card styling, non-highlighted card, filter chips,
  empty state, error state, and the create form's validation.
