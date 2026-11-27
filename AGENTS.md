# AGENTS.md — working on Zylu People

This repository was built specification-first. Read the specs before changing code,
and keep the business rule in exactly one place.

## Read first

1. [`spec/01-product-spec.md`](spec/01-product-spec.md) — the rule and acceptance criteria
2. [`spec/02-api-spec.md`](spec/02-api-spec.md) — HTTP contract
3. [`spec/03-ui-spec.md`](spec/03-ui-spec.md) — screens and highlight treatment
4. [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — how the pieces fit
5. [`docs/AI-USAGE.md`](docs/AI-USAGE.md) — workflow and defects already fixed

## Non-negotiable rules

- **Do not re-implement the highlight rule in Flutter.** The client renders
  `is_highlighted` / `is_long_tenure` from the API. A test asserts this.
- **"More than five years" is strict.** `joined_on + 5 years < today`; exactly five
  years today is **not** highlighted. Do not replace this with `years >= 5`.
- **Status gate is mandatory.** Inactive employees are never highlighted, even with
  20 years of tenure.
- **Keep the definitions in sync** in `backend/app/Models/Employee.php`:
  `longTenureCutoff()`, the `is_long_tenure` accessor, and `scopeLongTenure`.
- **Keep enums in sync** between `Employee::DEPARTMENTS`/`STATUSES` and
  `frontend/lib/models/employee.dart`.
- **Employee codes are server-generated.** Never accept a client-supplied code.

## Commands

```bash
# Backend
cd backend
php artisan migrate:fresh --seed
php artisan serve --host=127.0.0.1 --port=8000
php artisan test

# Frontend
cd frontend
flutter pub get
flutter run -d chrome
flutter test
flutter analyze
```

## Code map

| Concern | File |
| --- | --- |
| Rule / derived fields | `backend/app/Models/Employee.php` |
| List filters, sorting, stats | `backend/app/Http/Controllers/Api/V1/EmployeeController.php` |
| Validation | `backend/app/Http/Requests/StoreEmployeeRequest.php`, `UpdateEmployeeRequest.php` |
| JSON shape | `backend/app/Http/Resources/EmployeeResource.php` |
| Demo data / boundaries | `backend/database/seeders/EmployeeSeeder.php` |
| HTTP client / error mapping | `frontend/lib/data/api_employee_repository.dart` |
| Load state / filters / CRUD | `frontend/lib/state/employee_controller.dart` |
| Highlight UI | `frontend/lib/widgets/employee_card.dart`, `employee_badges.dart` |
| Form | `frontend/lib/screens/employee_form_screen.dart` |

## Definition of done

- `php artisan test` passes.
- `flutter test` and `flutter analyze` pass.
- New behaviour is covered by a test that would fail without the change.
- API/spec docs updated when the contract changes.
- The rule still has a single definition; no copy-pasted date logic.

## Style

- Match the existing Laravel/Flutter structure and naming.
- Prefer small, focused widgets and private helpers over god-widgets.
- Use `ApiException` for API failures; surface field errors on the form.
- Keep user-facing copy in sentence case and explain the "more than five years"
  rule accurately.
