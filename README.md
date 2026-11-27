# Zylu People — Employee Directory

An AI-native take-home for Zylu: a **Laravel 13 API** and a **Flutter 3.50 client**
for browsing, adding, editing, and removing employees. Employees who are **active
and have completed more than five years** with the organisation are highlighted in
green, exactly as the exercise requires.

<p align="center">
  <img src="docs/screenshots/directory.jpg" alt="Employee directory with long-serving staff highlighted in green" width="820" />
</p>

| Employee detail | Add / edit form |
| --- | --- |
| <img src="docs/screenshots/detail.jpg" alt="Employee detail sheet" width="410" /> | <img src="docs/screenshots/form.jpg" alt="Employee form" width="410" /> |

---

## The requirement, implemented

> Employees who are active and have completed more than 5 years with the
> organization should be highlighted in green.

An employee is highlighted when **both** conditions hold:

```text
status == "active"  AND  joined_on + 5 years < today
```

The second condition is a strict calendar comparison, not a rounded display value.
Boundary behaviour is locked in by automated tests:

| joined_on | status | Highlighted? | Why |
| --- | --- | --- | --- |
| today − 5 years − 1 day | active | **Yes** | More than five completed years |
| today − 5 years | active | No | Exactly five years is not *more than* five |
| today − 5 years + 1 day | active | No | 4 years 364 days |
| today − 10 years | inactive | No | Status gate fails |
| today − 4 years | active | No | Tenure gate fails |

The rule lives in **one place**: `backend/app/Models/Employee.php`
(`is_highlighted` accessor + `highlighted` query scope). The API sends
`is_highlighted` and `is_long_tenure`; the Flutter client renders those flags and
never re-derives the rule. That keeps SQL, the API, and the UI from drifting apart.

## Features

- Employee directory with responsive card grid (phone, tablet, desktop/web)
- Green highlight treatment: tinted surface, green border, accent bar, avatar ring,
  and a "5+ years" badge
- Search across name, email, employee code, department, and designation
- Filters: All / Active / Inactive / 5+ yrs + department
- Summary counters (total, active, highlighted) that stay stable while filtering
- Create, view, edit, and delete employees with confirmation
- Server-side validation with Laravel 422 field errors mapped back onto the form
- Auto-generated employee codes (`ZYL-0001`, `ZYL-0002`, …)
- Loading skeletons, empty states, error + retry, pull-to-refresh
- Light and dark themes, WCAG-friendly contrast, semantic labels for screen readers
- Automated coverage of the business rule, API contract, state, and widgets

## Stack

| Layer | Choice | Notes |
| --- | --- | --- |
| API | PHP 8.5 / Laravel 13 | REST, FormRequests, API Resources |
| Database | SQLite (default) / MySQL | Zero-setup for reviewers; MySQL via `.env` |
| Client | Flutter 3.50 / Dart 3.14 | Material 3, `http`, `intl` |
| State | `ChangeNotifier` + repository | No heavy state-management dependency |
| Tests | PHPUnit + `flutter_test` | 23 backend, 29 frontend |

## Repository layout

```text
.
├── spec/                     # Specification written before implementation
│   ├── 01-product-spec.md    # Requirements, rule definition, acceptance criteria
│   ├── 02-api-spec.md        # Endpoints, payloads, validation, errors
│   ├── 03-ui-spec.md         # Screens, states, responsive and highlight rules
│   ├── 04-test-plan.md       # Requirement → test traceability + manual QA
│   └── 05-decisions.md       # Architecture decision records
├── backend/                  # Laravel API
│   ├── app/Models/Employee.php
│   ├── app/Http/Controllers/Api/V1/EmployeeController.php
│   ├── app/Http/Requests/…   # Store/Update validation
│   ├── app/Http/Resources/EmployeeResource.php
│   ├── database/seeders/EmployeeSeeder.php
│   └── tests/                # Feature + unit tests
├── frontend/                 # Flutter client
│   ├── lib/models/           # Employee, draft, stats
│   ├── lib/data/             # Repository interface + HTTP implementation
│   ├── lib/state/            # EmployeeController (load, filter, CRUD)
│   ├── lib/screens/          # Directory, form, detail sheet
│   ├── lib/widgets/          # Card, badges, stats, status views
│   └── test/                 # Model, API, controller, widget tests
├── docs/                     # Architecture, AI workflow, screenshots
├── AGENTS.md                 # Guardrails for future AI coding agents
└── README.md
```

## Quick start

**Prerequisites:** PHP 8.3+ with `pdo_sqlite`, Composer, Flutter 3.50+ (Dart 3.14+).
Check with `php -v`, `composer -V`, `flutter --version`.

### 1. Backend (terminal 1)

```bash
cd backend
composer install
cp .env.example .env          # skip if .env already exists
php artisan key:generate
touch database/database.sqlite
php artisan migrate --seed
php artisan serve --host=127.0.0.1 --port=8000
```

Verify it is alive:

```bash
curl http://127.0.0.1:8000/api/v1/employees
```

You should see 14 seeded employees and `meta.stats.highlighted = 6`.

### 2. Frontend (terminal 2)

```bash
cd frontend
flutter pub get

# Web (recommended for a quick review)
flutter run -d chrome

# or macOS desktop
flutter run -d macos
```

The default API URL is `http://127.0.0.1:8000/api/v1`. Override it when needed:

```bash
# Explicit value (also works for a physical device on your LAN)
flutter run -d chrome --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1

# Android emulator (10.0.2.2 is the host machine)
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

> Local HTTP is enabled for development on Android (`usesCleartextTraffic`) and
> macOS (`com.apple.security.network.client`). Use HTTPS in production.

### Demo data

`php artisan migrate:fresh --seed` recreates 14 employees with deliberate edge
cases: exactly five years (not highlighted), five years and one day (highlighted),
inactive veterans (not highlighted), and recent hires. Dates are relative to the
day you seed, so the boundaries stay meaningful.

## Tests

```bash
# Backend: 23 tests, 128 assertions
cd backend && php artisan test

# Frontend: 29 tests
cd frontend && flutter test
cd frontend && flutter analyze
```

The test suite covers the five highlight boundaries, filters, validation, 422 error
mapping, CRUD, highlight rendering, empty/error states, and the responsive grid.
See [`spec/04-test-plan.md`](spec/04-test-plan.md) for the traceability matrix.

## API at a glance

Base URL: `http://127.0.0.1:8000/api/v1`

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/employees` | List with derived flags, stats, departments; optional `search`, `status`, `department`, `highlighted`, `sort`, `direction` |
| `POST` | `/employees` | Create (server generates `employee_code`) |
| `GET` | `/employees/{id}` | Show one |
| `PUT/PATCH` | `/employees/{id}` | Update |
| `DELETE` | `/employees/{id}` | Delete |

Full contract, validation rules, and error shapes:
[`spec/02-api-spec.md`](spec/02-api-spec.md).

## Design notes and trade-offs

- **Server-owned business rule.** The client trusts `is_highlighted`. Tests assert
  the client does not recompute it from `years_of_service`.
- **One fetch, local filtering.** The directory is small, so search/filter feel
  instant; the API still supports the same filters for other consumers.
- **No pagination in v1.** Deliberate for a 14-person directory; the API is ready
  for it once the dataset grows (see ADR-004).
- **SQLite by default.** Reviewers need no database server. Switching to MySQL is
  a `.env` change plus `php artisan migrate`.
- **Employee codes are server-generated** and ignored if a client tries to supply
  one, preventing identifier tampering.
- **Stats are unfiltered** so summary cards remain a stable overview while the list
  is narrowed.

More context: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) and
[`spec/05-decisions.md`](spec/05-decisions.md).

## AI-native workflow

This project was built **specification-first** with an AI coding agent:

1. Wrote the product, API, and UI specs before generating application code.
2. Generated the Laravel model, migration, requests, resource, controller, seeder,
   and tests from the API spec.
3. Generated the Flutter models, repository, controller, screens, and widget tests
   from the UI spec.
4. Used failing tests to find and fix real defects (including a 0-pixel form body
   and Laravel's 404 exception mapping), then verified the running app in a browser
   through create → edit → delete.

The full prompt/workflow log, including defects caught and guardrails used, is in
[`docs/AI-USAGE.md`](docs/AI-USAGE.md). [`AGENTS.md`](AGENTS.md) encodes the rules a
future agent must preserve (single source of truth, boundary behaviour, test
commands).

## Limitations / next steps

Authentication and role-based permissions, pagination, optimistic updates, profile
photos, audit history, CSV import/export, and CI are intentionally out of scope for
this exercise. See the ADRs for the reasoning and suggested sequencing.

---

Built as an interview exercise for Zylu. Not intended for production use as-is.
