# Architecture Decision Records

Short, dated records of the choices that matter. Status: **accepted**.

## ADR-001 — The backend owns the highlight rule

**Context.** "Active and more than five years" combines status and a date
calculation. If both the API and the Flutter client compute it, they can disagree
(timezones, leap days, rounding).

**Decision.** Compute `is_long_tenure` and `is_highlighted` in the Laravel model and
send both flags. Flutter renders `is_highlighted` and never derives it.

**Consequences.** One implementation to test and change. A client test asserts that
a server `false` wins even when the tenure looks long. Other clients get the same
behaviour for free.

## ADR-002 — "More than five years" is a strict calendar comparison

**Context.** `years_of_service` is rounded to one decimal for display, so `5.0`
could mean anywhere from 4.95 to 5.05 years.

**Decision.** Highlight only when `joined_on < today − 5 years`. An employee who
completes exactly five years today is not yet highlighted. Display formatting is
never used for the decision.

**Consequences.** Predictable, testable boundaries; the five boundary cases are
covered by unit, feature, and widget tests.

## ADR-003 — SQLite by default, MySQL supported

**Context.** Reviewers should be able to run the project without installing a
database server.

**Decision.** Default `DB_CONNECTION=sqlite` with `database/database.sqlite`.
Eloquent and the migration use portable column types; switching to MySQL is an
`.env` change.

**Consequences.** Zero-setup review. SQLite's `LIKE` is case-insensitive for ASCII,
which is sufficient for the seeded English data. For production, use MySQL and add
a case-insensitive collation/functional index if needed.

## ADR-004 — No pagination in v1

**Context.** The directory is 14 people; pagination adds UI and API complexity with
no user benefit at this size.

**Decision.** Return the full list. The controller, repository, and resource are
structured so pagination can be added at the API and consumed without changing the
highlight rule.

**Consequences.** Instant local filtering. Revisit when the dataset approaches a few
hundred rows or when the API is used by other clients.

## ADR-005 — Fetch once, filter locally

**Context.** Search and filter should feel immediate, but the API should also be
usable by other consumers.

**Decision.** The Flutter app fetches the directory once and filters the loaded set
in `EmployeeController`. The API still implements `search`, `status`, `department`,
and `highlighted` filters for other clients and for future server-side use.

**Consequences.** No network chatter while typing; the visible list is always a
subset of a server-provided snapshot. Refresh/pull-to-refresh re-syncs.

## ADR-006 — `ChangeNotifier` + repository injection

**Context.** The app has one screen of state and a handful of operations; adding a
large state-management package would obscure the logic.

**Decision.** Use a small `EmployeeController extends ChangeNotifier`, injected with
an `EmployeeRepository` interface. Widgets use `ListenableBuilder`.

**Consequences.** No extra dependencies; the controller is unit-testable and widgets
can inject a fake. If the app grows, the controller can be split or migrated to a
provider/Riverpod without touching the repository contract.

## ADR-007 — Server-generated employee codes

**Context.** Employee codes are identifiers; letting clients choose them invites
duplicates and tampering.

**Decision.** `employee_code` is not fillable. The model assigns `ZYL-####` on
create; the unique index is the final concurrency guard.

**Consequences.** Predictable identifiers and a simple form. Bulk imports would need
an explicit code-allocation strategy.

## ADR-008 — Summary stats are unfiltered

**Context.** If stats changed with every filter, the overview would be less useful
and users could not tell whether a filter or the data changed.

**Decision.** `meta.stats` always describes the full population; `meta.total`
describes the filtered result.

**Consequences.** Stable summary cards. The UI shows "Showing X of Y" to make the
relationship clear.

## ADR-009 — No authentication in v1

**Context.** The exercise evaluates full-stack delivery and the highlight rule, not
identity.

**Decision.** Leave authentication/authorisation out of scope and document it.

**Consequences.** The API must not be exposed publicly as-is. Adding Sanctum and
role policies is the first production task.

## ADR-010 — Version the API under `/api/v1`

**Context.** A mobile client and possible future consumers benefit from an explicit
contract version.

**Decision.** All routes live under `/api/v1`; the Flutter client's base URL includes
the version.

**Consequences.** A future breaking change can ship as `/api/v2` while older clients
continue to work.

## ADR-011 — CORS is environment-driven

**Context.** The Flutter web build runs on a different origin from the API.

**Decision.** `config/cors.php` reads a comma-separated `CORS_ALLOWED_ORIGINS`,
defaulting to `*` for local development. Production should set explicit origins.

**Consequences.** Reviewers can run web immediately; production deployments must
configure the variable rather than relying on the permissive default.
