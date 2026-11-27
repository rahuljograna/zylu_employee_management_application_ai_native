# Zylu Employee Directory — Product Specification

**Version:** 1.0 · **Status:** Implemented · **Owner:** Rahul Jograna

## 1. Problem statement

Zylu needs a small, dependable employee directory that the people team can use to
see everyone in the company at a glance. The directory must make long-serving,
currently active employees visually obvious, because those are the people the
company wants to recognise and retain.

## 2. Goal

Ship a two-tier application:

| Layer    | Technology              | Responsibility                                   |
| -------- | ----------------------- | ------------------------------------------------ |
| Backend  | PHP 8.4+ / Laravel 12   | System of record, validation, business rules, API |
| Frontend | Flutter 3.50+           | Directory UI, forms, highlighting, filtering      |
| Database | SQLite (dev) / MySQL (prod) | Employee persistence                          |

The backend owns the business rules. The Flutter client never re-derives the
highlight decision — it renders the `is_highlighted` flag returned by the API.

## 3. Core requirement (verbatim)

> The application should display all employees. Employees who are active and
> have completed more than 5 years with the organization should be highlighted
> in green.

### 3.1 Precise rule definition

An employee is **highlighted** when **both** conditions hold:

1. `status == "active"`, and
2. `joined_on` is **strictly before** the date five years ago today.

Formally, with `today` = server date in `Asia/Kolkata`:

```
is_long_tenure = joined_on + 5 years < today
is_highlighted = status == active && is_long_tenure
```

Boundary cases (all covered by automated tests):

| joined_on          | status   | Result        | Why                              |
| ------------------ | -------- | ------------- | -------------------------------- |
| today − 5y − 1 day | active   | **highlighted** | More than 5 completed years    |
| today − 5y         | active   | not highlighted | Exactly 5 years, not "more than" |
| today − 5y + 1 day | active   | not highlighted | 4 years 364 days               |
| today − 10y        | inactive | not highlighted | Status gate fails              |
| today − 4y         | active   | not highlighted | Tenure gate fails              |

`years_of_service` is reported to one decimal place for display (days ÷ 365.25),
but the highlight decision uses calendar-date comparison, not the rounded number.

## 4. Functional requirements

| ID    | Requirement                                                                 | Priority |
| ----- | --------------------------------------------------------------------------- | -------- |
| FR-1  | List all employees with name, code, department, designation, tenure, status | Must     |
| FR-2  | Highlight eligible employees in green (card tint, border, badge)             | Must     |
| FR-3  | Search employees by name, email, code, department, designation               | Should   |
| FR-4  | Filter by status (all/active/inactive) and by "5+ years" highlight           | Should   |
| FR-5  | Create a new employee with validation and auto-generated employee code       | Should   |
| FR-6  | View employee details                                                            | Should   |
| FR-7  | Edit an existing employee                                                    | Should   |
| FR-8  | Delete an employee with confirmation                                          | Should   |
| FR-9  | Summary counters: total, active, highlighted                                 | Should   |
| FR-10 | Empty, loading, and error states with retry                                  | Must     |
| FR-11 | Responsive layout (phone, tablet, desktop/web)                               | Should   |

## 5. Non-functional requirements

- **Correctness:** business rule enforced in one place (Laravel model accessor) and unit-tested.
- **Validation:** server-side validation is authoritative; client mirrors it for UX only.
- **Performance:** list endpoint target < 100 ms for 1,000 seeded employees on SQLite (indexed on `status, joined_on`).
- **Portability:** SQLite by default so reviewers can run with zero DB setup; MySQL supported via `.env`.
- **Observability:** structured JSON errors, request validation messages surfaced in the UI.
- **Security:** mass-assignment protection, no secrets in the repo, CORS restricted to configured origins outside local dev.

## 6. Out of scope (v1)

Authentication/authorisation, payroll, document uploads, org chart, audit history,
soft deletes, email notifications, offline caching.

## 7. Data model

```
employees
  id             bigint PK
  employee_code  string(16) unique   // ZYL-0001, auto-generated
  first_name     string(60)
  last_name      string(60)
  email          string unique
  phone          string(24) nullable
  department     enum(9 values)      // see API spec
  designation    string(80)
  joined_on      date
  status         enum(active, inactive) default active
  created_at, updated_at
```

Derived (not persisted): `full_name`, `years_of_service`, `is_long_tenure`,
`is_highlighted`.

## 8. Acceptance criteria

1. `GET /api/v1/employees` returns every seeded employee with derived flags.
2. The Flutter directory renders each employee; highlighted rows are visibly green
   and carry a "5+ years" badge, verified by widget tests.
3. Boundary-case employees (exactly 5 years, inactive long-tenure) are **not** green.
4. Create/edit/delete work end-to-end and the list reflects changes immediately.
5. `php artisan test` and `flutter test` pass.
6. A reviewer can start both apps using only the README instructions.
