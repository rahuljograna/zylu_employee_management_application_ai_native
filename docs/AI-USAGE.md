# AI-Native Development Log

This document records how the application was built with an AI coding agent, what
the agent produced, which defects the verification loop caught, and how the result
was checked. It is intentionally candid: the value of an AI-native workflow is not
that code appeared quickly, but that the specification, tests, and runtime checks
kept the generated code honest.

## 1. Tooling

| Item | Value |
| --- | --- |
| Agent | OpenCode coding agent (DeepSeek V4.1 Flash Free) |
| Capabilities used | File read/write/edit, shell execution, test runners, browser automation, screenshots |
| Backend | PHP 8.5.11, Composer 2.10, Laravel 13.44 |
| Frontend | Flutter 3.50.0, Dart 3.14.0, Chrome + macOS targets |
| Database | SQLite |

No scaffolding, model, or UI file was accepted without being read and exercised.

## 2. Workflow

### Phase 0 — Discovery

- Confirmed the working directory was empty.
- Checked installed toolchains (`php`, `composer`, `flutter`, `dart`, `sqlite3`).
- Noted the Flutter version's Material package layout (`material_ui`) before
  writing UI code, to avoid generating code for the wrong API surface.

### Phase 1 — Specification first

Before generating application code, the agent wrote:

- `spec/01-product-spec.md` — problem, precise rule, boundary table, requirements,
  acceptance criteria.
- `spec/02-api-spec.md` — endpoints, payloads, validation, errors, CORS.
- `spec/03-ui-spec.md` — screens, states, highlight treatment, responsive rules,
  testability.

The key decision made here: **the server owns the highlight rule**, and the client
renders the returned flag. This prevented two implementations of a date rule from
drifting apart.

### Phase 2 — Backend

Generated with Laravel generators, then implemented against the API spec:

- migration, `Employee` model with accessors/scopes, factory, seeder
- `StoreEmployeeRequest`, `UpdateEmployeeRequest`, `EmployeeResource`
- versioned `EmployeeController` with filtering, sorting, stats
- feature and unit tests

**Defects found by running tests (not by inspection):**

1. `highlighted=true` was rejected by Laravel's `boolean` rule, which accepts
   `1/0` but not the literal strings `"true"/"false"` in query parameters.
   Fixed with an explicit `in:true,false,1,0` rule.
2. The custom 404 renderer for `ModelNotFoundException` never fired because
   Laravel wraps route-binding failures in `NotFoundHttpException`. Fixed by
   inspecting the previous exception and returning `{"message": "Employee not found."}`.
3. `full_name` kept double spaces when names contained padding. Fixed by
   normalising whitespace in the accessor.
4. Two test expectations were wrong (sort direction semantics and a payload date
   that accidentally fell inside the highlight window); the tests were corrected,
   not the production behaviour.

Result: **23 tests, 128 assertions, all passing.**

### Phase 3 — Flutter client

Built in layers so each could be tested independently:

- models + draft serialisation
- repository interface + HTTP implementation with timeout/422 mapping
- `EmployeeController` with load states, local filters, CRUD refresh
- theme, badges, card, stats, status views
- directory, detail sheet, form
- 29 tests across models, API contract, controller, and widgets

**Defects found by widget tests and browser review:**

1. **Zero-height form.** The form's bottom bar used a `Center` that expanded to the
   full scaffold height, leaving 0 px for the body. Fields were never built, so
   validation silently passed and the save button submitted an empty draft. A
   widget test exposed that `TextFormField` count was zero; fixed with
   `Center(heightFactor: 1)`.
2. **General form errors below the fold.** Transport errors were rendered at the
   bottom of a lazy `ListView`, so they were not built/visible after a failed save.
   Moved to the top of the form, above the fields.
3. Adapted imports and theme types to this Flutter release's `material_ui` package
   and `*ThemeData` classes; `flutter analyze` is clean.

### Phase 4 — End-to-end verification

The release web build was served locally and driven through the in-app browser:

- Fresh load: 14 employees, 12 active, 6 highlighted.
- Confirmed the boundary visually: Arjun Desai (5 years + 1 day) is green;
  Neha Kulkarni (exactly 5 years) is not; inactive veterans are not.
- Opened the detail sheet; verified all fields and the long-service banner.
- Edited a designation, saved, and confirmed the change through the API.
- Created an employee; verified `ZYL-0015` was generated and the new card rendered
  (not highlighted, as expected for a new hire).
- Deleted that employee through the confirmation dialog; count returned to 14.
- Captured the screenshots in `docs/screenshots/`.

Browser console showed no errors during these flows.

## 3. Guardrails used

- **Spec before code**, with acceptance criteria that map to tests.
- **One rule, one place**: model accessor + shared cutoff + SQL scope.
- **Tests encode the boundary cases**, including exactly-five-years and inactive
  long-tenure employees.
- **No secrets** committed; `.env` is gitignored and `.env.example` documents keys.
- **Review generated code by execution**: migrations, seeders, endpoints, forms,
  and error paths were run, not just compiled.
- **Conventional structure**: Laravel requests/resources/controllers, Flutter
  models/repository/controller/widgets — easy for a reviewer to navigate.
- **Client trusts the server** for derived flags; a test asserts this explicitly.

## 4. Representative prompt sequence

The work was driven by short, verifiable prompts rather than one monolithic request:

1. "Build a Laravel API for employees with fields …, and compute whether an
   employee is active with more than five years of service. Write the spec first."
2. "Add boundary tests: exactly five years, five years + 1 day, inactive veteran."
3. "Implement the Flutter directory: stats, search, filters, green highlight,
   detail sheet, add/edit form, empty/error states."
4. "Run the analyzer and tests; fix any failures."
5. "Run the app against the live API and verify create/edit/delete end to end."

Each step ended with a concrete check (test run, curl, analyzer, browser action).

## 5. What I would do next

- Add authentication/authorisation and an audit trail for edits.
- Add pagination + server-side search once the directory grows beyond a few hundred.
- Add CI (GitHub Actions) running `php artisan test`, `flutter test`, and
  `flutter analyze` on every push.
- Add a contract test that validates the OpenAPI schema, and generate the Dart
  client from it.
- Add golden tests for light/dark card rendering across breakpoints.
- Add a small E2E suite (Patrol/Playwright) for the critical create/edit/delete flow.

## 6. Reproducing the verification

```bash
cd backend && php artisan test
cd frontend && flutter test && flutter analyze
```

Manual walkthrough: seed the database, start both apps, and follow
`spec/04-test-plan.md` §3.
