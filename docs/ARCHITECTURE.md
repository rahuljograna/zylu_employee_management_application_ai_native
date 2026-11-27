# Architecture

## 1. System overview

```text
┌──────────────────────────────┐          HTTP/JSON          ┌──────────────────────────────┐
│ Flutter client               │  ───────────────────────▶   │ Laravel 13 API               │
│                              │                             │                              │
│ EmployeeDirectoryScreen      │  GET    /api/v1/employees   │ routes/api.php               │
│   └ EmployeeController       │  POST   /api/v1/employees   │   └ EmployeeController       │
│       └ EmployeeRepository ◀─┼─────────────────────────────┤       ├ Store/UpdateRequest  │
│           └ ApiEmployee…     │  PUT    /employees/{id}     │       ├ EmployeeResource     │
│                              │  DELETE /employees/{id}     │       └ Employee model       │
└──────────────────────────────┘                             └──────────────┬───────────────┘
                                                                            │
                                                                     ┌──────▼───────┐
                                                                     │ SQLite/MySQL │
                                                                     └──────────────┘
```

The backend is the system of record and the only place business rules are evaluated.
The Flutter app is a thin, typed client with local presentation state.

## 2. Backend

### 2.1 Request lifecycle (list)

1. `GET /api/v1/employees` hits `routes/api.php` (versioned prefix `v1`).
2. `EmployeeController@index` validates query parameters (`search`, `status`,
   `department`, `highlighted`, `sort`, `direction`). Invalid values return 422.
3. Eloquent scopes (`search`, `highlighted`) and `when()` clauses build the query.
4. `EmployeeResource` serialises each row, including computed fields:
   `full_name`, `years_of_service`, `is_long_tenure`, `is_highlighted`.
5. The response also carries `meta.stats` (unfiltered aggregates) and
   `meta.departments` (canonical list for the form dropdown).

### 2.2 Where the highlight rule lives

`Employee` exposes two accessors:

```php
is_long_tenure  => joined_on < today - 5 years
is_highlighted  => status === 'active' && is_long_tenure
```

`Employee::longTenureCutoff()` is shared by the accessor and the
`scopeLongTenure` SQL scope, so the in-memory and database definitions cannot
diverge. `scopeHighlighted` adds the status gate. Stats use the same scope.

`years_of_service` is **display-only**: calendar days ÷ 365.25, rounded to one
decimal. The highlight decision never uses that rounded number.

### 2.3 Write path

- `StoreEmployeeRequest` / `UpdateEmployeeRequest` normalise email casing and
  trim the phone, then validate. `employee_code` is not fillable, so a client
  cannot set or overwrite it.
- `Employee::booted()` assigns the next sequential code on create. The unique
  index is the final guard against a concurrent duplicate.
- `UpdateEmployeeRequest` reuses the store rules but ignores the current record
  for the email uniqueness check.
- `EmployeeResource` returns the fresh record, including recomputed flags.
- `DELETE` returns 204.

### 2.4 Error handling

- Validation → Laravel's standard 422 `{message, errors}` payload.
- Missing route model → a custom renderer maps `ModelNotFoundException` (wrapped
  by Laravel as `NotFoundHttpException`) to `{message: "Employee not found."}`.
- Unknown routes / server errors → JSON for `api/*` requests.

### 2.5 Timezone

`APP_TIMEZONE=Asia/Kolkata` (configurable in `.env`). "Today" for the five-year
rule is the server's calendar day, which is the organisation's day.

## 3. Frontend

### 3.1 Layers

| Layer | Responsibility |
| --- | --- |
| `models/` | Immutable `Employee`, `EmployeeDraft`, `EmployeeStats`, `EmployeeDirectory`; JSON parsing |
| `data/` | `EmployeeRepository` interface + `ApiEmployeeRepository` (HTTP, timeouts, 422 mapping) |
| `state/` | `EmployeeController` (ChangeNotifier): load state, filters, CRUD, saving flag |
| `screens/` | Directory, form, detail sheet; composition and navigation |
| `widgets/` | Presentational card, badges, stats, empty/error/skeleton views |

`EmployeeRepository` is an interface so widget tests inject `FakeEmployeeRepository`.
`ApiEmployeeRepository` accepts an `http.Client`, so contract tests use `MockClient`.

### 3.2 State flow

```text
initState → controller.load()
              │
              ├─ loading  → SkeletonList
              ├─ ready    → header (stats/search/filters) + cards
              └─ error    → ErrorState (or inline banner if data exists)

filter/search changes → notifyListeners → visibleEmployees recomputed locally
create/update/delete   → repository call → load(showLoading:false) → list refresh
```

`visibleEmployees` applies search + status + department filters to the loaded list.
The highlight flag is never recalculated: `Employee.isHighlighted` is parsed from
JSON, and a model test asserts a server "false" wins even when tenure looks long.

### 3.3 Highlight rendering

`EmployeeCard` branches on `employee.isHighlighted`:

- surface `#E8F5EC` (light) / `#12301F` (dark)
- 1.5 px `#2E7D32` border and 4 px accent bar
- green avatar ring
- `TenureBadge` ("5+ years") keyed `tenure-badge-<id>` for tests
- semantic label includes "Long-serving employee"

Inactive employees keep neutral surfaces and a grey status pill.

### 3.4 Error handling

`ApiEmployeeRepository` converts transport failures and non-2xx responses into
`ApiException(message, statusCode, fieldErrors)`. The form displays
`fieldErrors` under the matching inputs and a general banner for transport errors.
The directory shows a retryable full-page error when no data is available, or an
inline banner when a refresh fails but cached rows remain.

### 3.5 Responsiveness

- `< 600 px`: single column, 3 compact stat tiles
- `600–1024 px`: single column, content capped at 720 px
- `>= 1024 px`: card grid (cards capped at 540 px, so 2 columns near 1024 px and
  3 on wider screens), content capped at 1100 px

## 4. Testing strategy

| Level | Tool | What it protects |
| --- | --- | --- |
| Unit (PHP) | PHPUnit | Accessor boundaries, code generation, cutoff, formatting |
| Feature (PHP) | PHPUnit + `RefreshDatabase` | HTTP contract, validation, filters, stats, 404/422 |
| Unit (Dart) | `flutter_test` | JSON parsing, draft serialisation, formatting |
| Contract (Dart) | `MockClient` | Request shape, response parsing, error mapping |
| State (Dart) | `flutter_test` | Load/error states, filters, CRUD refresh |
| Widget (Dart) | `flutter_test` | Green styling, badge presence, filters, empty/error, form validation |

The five highlight boundaries are tested at the model level and through the HTTP
response, and the UI test asserts that the green treatment follows the server flag.

## 5. Deliberate omissions

- **No authentication**: the exercise is about the directory and the rule; adding
  auth would expand the surface without changing the core evaluation.
- **No pagination**: 14 rows; local filtering is instant. The controller and API
  are structured so pagination can be added without changing the rule.
- **No caching/offline store**: the app always reflects the API, which avoids stale
  highlight flags when dates or statuses change.

See `spec/05-decisions.md` for the trade-offs and next steps.
