# Test Plan

## 1. Strategy

- The business rule is tested at the **model** level and through the **HTTP API**.
- The API contract is tested with Laravel feature tests.
- The Flutter client is tested at four levels: model parsing, HTTP contract
  (`MockClient`), controller state, and widgets.
- Widget tests assert the **green treatment follows the server flag**, not a locally
  recomputed tenure value.

## 2. Automated coverage

### 2.1 Backend — `php artisan test`

| Requirement | Test |
| --- | --- |
| List returns every employee + derived fields | `EmployeeApiTest::test_index_returns_every_employee_with_derived_fields` |
| Exactly five years is not highlighted | `EmployeeApiTest::test_highlight_rule_boundaries` |
| Five years + 1 day is highlighted | same |
| Inactive long-tenure is not highlighted | same + `EmployeeModelTest::test_long_tenure_is_independent_of_status` |
| Model accessor boundaries | `EmployeeModelTest::test_highlight_requires_active_status_and_more_than_five_years` |
| Cutoff is five calendar years ago | `EmployeeModelTest::test_cutoff_is_five_calendar_years_ago` |
| Stats are unfiltered | `EmployeeApiTest::test_stats_ignore_active_filters` |
| Search / status / department / highlighted filters | `EmployeeApiTest::test_index_supports_search_status_department_and_highlight_filters` |
| Sorting | `EmployeeApiTest::test_index_sorts_by_name_and_tenure` |
| Create + code generation | `EmployeeApiTest::test_store_creates_employee_with_generated_code` |
| Client cannot set employee code | `EmployeeApiTest::test_store_ignores_client_supplied_employee_code` |
| Validation (required, future date, enums, phone) | `EmployeeApiTest::test_store_validates_input` |
| Duplicate email | `EmployeeApiTest::test_store_rejects_duplicate_email` |
| Update (own email allowed, recomputes flags) | `EmployeeApiTest::test_update_changes_record_and_allows_own_email` |
| Update rejects another employee's email | `EmployeeApiTest::test_update_rejects_email_used_by_another_employee` |
| Show / delete / 404 | `test_show_returns_single_employee`, `test_destroy_removes_employee`, `test_missing_employee_returns_404_with_message` |
| Invalid query params | `EmployeeApiTest::test_invalid_query_parameters_are_rejected` |
| Years-of-service formatting | `EmployeeModelTest::test_years_of_service_is_rounded_to_one_decimal` |
| Code sequence | `EmployeeModelTest::test_employee_codes_increment_sequentially` |

### 2.2 Frontend — `flutter test`

| Requirement | Test |
| --- | --- |
| JSON parsing, server-owned flags | `test/models/employee_test.dart` |
| Client does not recompute highlight | `employee_test.dart` → "does not recompute the highlight rule" |
| Draft serialisation (date-only, trimmed email, null phone) | `employee_test.dart` |
| Tenure/initials formatting | `employee_test.dart` |
| Request shape and response parsing | `test/data/api_employee_repository_test.dart` |
| 422 → field errors | `api_employee_repository_test.dart` |
| 404 message | `api_employee_repository_test.dart` |
| Load state, stats, filters, search, CRUD refresh | `test/state/employee_controller_test.dart` |
| Green card + badge for highlighted employee | `test/screens/employee_directory_screen_test.dart` |
| Neutral card + no badge for normal/inactive | same |
| Search and 5+ filter | same |
| Empty state, error + retry, detail sheet, wide grid | same |
| Required/email validation | `test/screens/employee_form_screen_test.dart` |
| Create success + pop | same |
| 422 mapping onto fields | same |
| Transport error banner | same |

**Current totals:** 23 backend tests / 128 assertions, 29 Flutter tests, analyzer clean.

## 3. Manual QA checklist

Start the backend and Flutter web app per the README, then:

| # | Action | Expected |
| --- | --- | --- |
| 1 | Open the directory | 14 employees; stats 14 / 12 / 6; six cards have green surfaces, borders, avatar rings, and a "5+ years" badge |
| 2 | Inspect Arjun Desai | Green ("5+ years"): joined 5 years + 1 day ago |
| 3 | Inspect Neha Kulkarni | **Not** green: joined exactly 5 years ago, badge absent |
| 4 | Inspect Sneha Patel / Divya Rao | Inactive: grey pill, not green, despite 7 / 9 years |
| 5 | Type "arjun" in search | Only Arjun remains; counter reads "Showing 1 of 14" |
| 6 | Click 5+ yrs | Six highlighted employees; counter reads "Showing 6 of 14" |
| 7 | Clear filters | All 14 return |
| 8 | Tap a card | Detail sheet with code, email, phone, department, designation, joined date, tenure, status; Edit/Delete |
| 9 | Edit designation and save | Snackbar "Employee updated."; card and API reflect the change |
| 10 | Add an employee with a unique email | Snackbar "Employee added"; new code (e.g. `ZYL-0015`); new hire is not highlighted |
| 11 | Submit an empty form | Required messages on first/last/email/designation; no API call |
| 12 | Submit a duplicate email | "The email has already been taken." under the email field |
| 13 | Delete an employee | Confirmation dialog; after delete, count decreases and snackbar confirms |
| 14 | Resize to < 600 px | Single column; filters wrap; FAB remains reachable |
| 15 | Resize to > 1024 px | Multi-column card grid, content capped at 1100 px |
| 16 | Stop the backend and press refresh | Inline error banner (or full error state with Retry if no data) |
| 17 | Restart backend and press Retry | Directory reloads |

## 4. Regression checklist for future changes

Any change touching the rule must keep these true:

- exactly five years → not highlighted
- five years + one day → highlighted
- inactive + long tenure → not highlighted
- active + long tenure → highlighted
- Flutter badge/colour follows `is_highlighted` only
- stats remain unfiltered
- `employee_code` cannot be set by a client
