# API Specification — `/api/v1`

Base URL (local): `http://127.0.0.1:8000/api/v1`

All requests/responses are JSON (`Content-Type: application/json`, `Accept: application/json`).
Dates are ISO-8601 calendar dates (`YYYY-MM-DD`). Timestamps are ISO-8601 UTC strings.

## Enumerations

**status:** `active` | `inactive`

**department:** `Engineering`, `Design`, `Product`, `Sales`, `Marketing`,
`Human Resources`, `Finance`, `Operations`, `Customer Success`

## Employee resource

```json
{
  "id": 1,
  "employee_code": "ZYL-0001",
  "first_name": "Ananya",
  "last_name": "Sharma",
  "full_name": "Ananya Sharma",
  "email": "ananya.sharma@zylu.com",
  "phone": "+91 98765 43210",
  "department": "Engineering",
  "designation": "Staff Engineer",
  "joined_on": "2016-04-11",
  "status": "active",
  "years_of_service": 10.6,
  "is_long_tenure": true,
  "is_highlighted": true,
  "created_at": "2026-11-27T09:00:00.000000Z",
  "updated_at": "2026-11-27T09:00:00.000000Z"
}
```

`is_highlighted = (status == "active") && (joined_on + 5 years < today)`.
`years_of_service` = days since `joined_on` ÷ 365.25, rounded to 1 decimal.

## Endpoints

### `GET /employees`

Returns all employees plus aggregate metadata. Optional query parameters:

| Param         | Type    | Description                                                      |
| ------------- | ------- | ---------------------------------------------------------------- |
| `search`      | string  | Case-insensitive match on name, email, code, department, title   |
| `status`      | enum    | `active` or `inactive`                                           |
| `department`  | enum    | Exact department match                                           |
| `highlighted` | boolean | `true` → only highlighted employees                              |
| `sort`        | enum    | `name` (default), `joined_on`, `years`, `department`             |
| `direction`   | enum    | `asc` (default) or `desc`                                        |

**200**

```json
{
  "data": [ /* Employee resources, sorted */ ],
  "meta": {
    "total": 14,
    "stats": { "total": 14, "active": 11, "inactive": 3, "highlighted": 5 },
    "departments": ["Customer Success", "Design", "Engineering", "..."]
  }
}
```

`meta.stats` always reflects the **unfiltered** population, so the UI summary cards
stay stable while filters are applied. `meta.total` is the number of rows in `data`.

### `GET /employees/{id}`

**200** Employee resource. **404** if missing.

### `POST /employees`

**201** with the created Employee resource and `Location` header.

Request body:

```json
{
  "first_name": "Rahul",
  "last_name": "Jograna",
  "email": "rahul@zylu.com",
  "phone": "+91 90000 00000",
  "department": "Engineering",
  "designation": "Full-Stack Engineer",
  "joined_on": "2021-06-01",
  "status": "active"
}
```

Validation:

| Field         | Rules                                                                 |
| ------------- | --------------------------------------------------------------------- |
| `first_name`  | required, string, max 60                                              |
| `last_name`   | required, string, max 60                                              |
| `email`       | required, valid email, max 190, unique                                |
| `phone`       | nullable, string, max 24, regex `^[0-9+()\-\s]*$`                     |
| `department`  | required, one of the enum values                                      |
| `designation` | required, string, max 80                                              |
| `joined_on`   | required, date, not in the future                                     |
| `status`      | required, `active` or `inactive`                                      |
| `employee_code` | ignored on create — always server-generated (`ZYL-####`)           |

**422** on validation failure:

```json
{
  "message": "The email has already been taken. (and 1 more error)",
  "errors": { "email": ["The email has already been taken."] }
}
```

### `PUT /employees/{id}`

Same body/validation as create, with `email` unique ignoring the current record.
**200** with updated resource. **404** if missing.

### `DELETE /employees/{id}`

**204** no content. **404** if missing.

## Error format

| Status | Shape                                                                 |
| ------ | --------------------------------------------------------------------- |
| 404    | `{ "message": "Employee not found." }`                                |
| 422    | `{ "message": "...", "errors": { "<field>": ["..."] } }`              |
| 500    | `{ "message": "Server error." }` (details only in server logs)        |

## CORS

Local development allows `http://localhost:*` and `http://127.0.0.1:*`.
Production origins are configured via the `CORS_ALLOWED_ORIGINS` environment
variable (comma-separated); the local default is `*`.

## Contract tests

`backend/tests/Feature/EmployeeApiTest.php` asserts every rule above, including
the five highlight boundary cases from the product spec.
