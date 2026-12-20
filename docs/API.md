# Markob API

This document describes every endpoint the Flutter app uses: authentication, then locations.
The backend must return responses in **exactly** this shape so the app works without changes.
The only thing the app changes is the base URL.

**Contract file:** `api/openapi.json` (OpenAPI 3.0.3). It is the source of truth;
this document is generated from it. If they disagree, the contract wins.

**How to verify your backend:** run Prism as a proxy between the app and your server:
```bash
npx @stoplight/prism-cli@5 proxy api/openapi.json https://your-backend.com -p 4010 --errors
```
Every request and response is validated against the contract. Violations appear in the terminal.

---

## General rules

| Rule | Detail |
|---|---|
| Base URL | The app reads it from one place. Default for development: `http://localhost:4010` |
| Content-Type | `application/json` for all requests and responses |
| Authentication | `Authorization: Bearer <access_token>` on protected endpoints |
| Access token | JWT, 15 minutes, includes `sub`, `role`, `iss`, `aud`, `exp` |
| Refresh token | Opaque, 30 days, stored on the server, single-use with 30s grace window |
| Reuse detection | If a rotated refresh token is reused, end that device session |
| Phone format | Always `+201XXXXXXXXX` (E.164, Egypt). The app normalizes before sending |
| Password | 8-128 chars, at least one letter and one digit. Hashed with Argon2id or bcrypt |
| Unknown fields | The server must reject any unknown field with 422 |
| Rate limiting | Return 429 with `Retry-After` header (seconds) |
| Suspension | Check `account_status` on every request. Return 403 `ACCOUNT_SUSPENDED` if suspended |

## Error response shape

Every error (4xx, 5xx) uses this shape:

```json
{
  "code": "ERROR_CODE",
  "message": "Human-readable message",
  "fields": {
    "field_name": "Validation message"
  },
  "rejection_reason": "Only for APPLICATION_REJECTED"
}
```

- `code`: always present, one of the codes listed below
- `message`: always present
- `fields`: only for VALIDATION_FAILED, one entry per invalid field
- `rejection_reason`: only for APPLICATION_REJECTED

## Error codes

| Code | HTTP | Meaning |
|---|---|---|
| `VALIDATION_FAILED` | 422 | One or more fields are invalid |
| `PHONE_TAKEN` | 409 | Phone number already registered |
| `INVALID_CREDENTIALS` | 401 | Wrong phone or password (same message for both) |
| `APPLICATION_PENDING` | 403 | Company application is under review |
| `APPLICATION_REJECTED` | 403 | Company application was rejected (includes reason) |
| `APPLICATION_NOT_REJECTED` | 409 | Tried to resubmit but the application is not rejected |
| `ACCOUNT_SUSPENDED` | 403 | Account is suspended |
| `ROLE_NOT_SUPPORTED` | 403 | Role cannot sign in (e.g. driver) |
| `INVALID_REFRESH_TOKEN` | 401 | Refresh token is invalid, expired, or already used |
| `UNAUTHENTICATED` | 401 | Missing or invalid access token |
| `WRONG_CURRENT_PASSWORD` | 422 | Current password is wrong (change password) |
| `WRONG_PASSWORD` | 401 | Wrong password (delete account) |
| `TOO_MANY_ATTEMPTS` | 429 | Rate limited |
| `NOT_FOUND` | 404 | Resource not found |
| `INTERNAL_ERROR` | 500 | Server error |

---

## Endpoints

### POST `/auth/register/customer` 🔓

**Create a customer account and sign in (R5, R20)**

**Request:**

```json
{
  "full_name": "منى حسن",
  "mobile_number": "+201012345678",
  "password": "Markob2026",
  "accepted_terms_version": "2026-12-01",
  "device_name": "Pixel 8"
}
```

| Field | Type | Required | Rules |
|---|---|---|---|
| `full_name` | string | ✅ | min: 2 · max: 150 |
| `mobile_number` | string | ✅ | pattern: `^\+201[0125][0-9]{8}$` · Egyptian mobile in E.164 form. The app normalizes 010..., +20 and Arabic digits  |
| `password` | string | ✅ | pattern: `^(?=.*[A-Za-z\u0621-\u064A])(?=.*[0-9\u0660-\u0669]).+$` · min: 8 · max: 128 · format: password · At least 8 characters with at least one letter and one digit (R15). Never logged |
| `accepted_terms_version` | string | ✅ | max: 20 · Version of the terms the user ticked (R24). Must equal the server's current vers |
| `device_name` | string | — | max: 80 · Shown later in a device list |

**Response 201:** Account created; the customer is signed in

```json
{
  "access_token": "string",
  "token_type": "string",
  "expires_in": 900,
  "refresh_token": "string",
  "refresh_expires_in": 2592000,
  "user": {
    "id": 1,
    "full_name": "منى حسن",
    "mobile_number": "+201012345678",
    "role": "string",
    "company_id": null
  }
}
```

**Response 409:** The number already has an account

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 422:** Invalid fields

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 429:** Too many attempts

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

---

### POST `/auth/register/company` 🔓

**Send a company admin application. No tokens until approved (R7, R22)**

Always creates a new PENDING company, even when the name matches an existing one. More admins for an approved company are added only by platform staff, never through this endpoint.

**Request:**

```json
{
  "full_name": "منى حسن",
  "mobile_number": "+201012345678",
  "password": "Markob2026",
  "company_name": "الدلتا ترانس",
  "contact_email": "string",
  "accepted_terms_version": "2026-12-01"
}
```

| Field | Type | Required | Rules |
|---|---|---|---|
| `full_name` | string | ✅ | min: 2 · max: 150 |
| `mobile_number` | string | ✅ | pattern: `^\+201[0125][0-9]{8}$` · Egyptian mobile in E.164 form. The app normalizes 010..., +20 and Arabic digits  |
| `password` | string | ✅ | pattern: `^(?=.*[A-Za-z\u0621-\u064A])(?=.*[0-9\u0660-\u0669]).+$` · min: 8 · max: 128 · format: password · At least 8 characters with at least one letter and one digit (R15). Never logged |
| `company_name` | string | ✅ | min: 2 · max: 150 |
| `contact_mobile` | string | — | — |
| `contact_email` | string | — | max: 254 · format: email |
| `accepted_terms_version` | string | ✅ | max: 20 |

**Response 202:** Application received and waiting for review

```json
{
  "application_status": "string"
}
```

**Response 409:** The number already has an account

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 422:** Invalid fields

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 429:** Too many attempts

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

---

### POST `/auth/register/company/resubmit` 🔓

**Edit and resend a rejected application with the same number (R14)**

Needs the number and password, so nobody can change someone else's application. The password is checked first: a wrong one always gives 401, so the status of the account is not revealed.

**Request:**

```json
{
  "mobile_number": "+201012345678",
  "password": "string",
  "company_name": "string",
  "contact_email": "string"
}
```

| Field | Type | Required | Rules |
|---|---|---|---|
| `mobile_number` | string | ✅ | pattern: `^\+201[0125][0-9]{8}$` · Egyptian mobile in E.164 form. The app normalizes 010..., +20 and Arabic digits  |
| `password` | string | ✅ | min: 1 · max: 128 · format: password |
| `company_name` | string | ✅ | min: 2 · max: 150 |
| `contact_mobile` | string | — | — |
| `contact_email` | string | — | max: 254 · format: email |

**Response 202:** Back under review

```json
{
  "application_status": "string"
}
```

**Response 401:** Wrong number or password

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 409:** There is no rejected application to resend

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 422:** Invalid fields

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 429:** Too many attempts

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

---

### POST `/auth/login` 🔓

**Sign in with number and password (R1)**

Pending, rejected and suspended states are returned only after a correct password (R22), and never with tokens. Wrong number and wrong password give the same answer in the same time: the server hashes a dummy password for unknown numbers.

**Request:**

```json
{
  "mobile_number": "+201012345678",
  "password": "string",
  "device_name": "string"
}
```

| Field | Type | Required | Rules |
|---|---|---|---|
| `mobile_number` | string | ✅ | pattern: `^\+201[0125][0-9]{8}$` · Egyptian mobile in E.164 form. The app normalizes 010..., +20 and Arabic digits  |
| `password` | string | ✅ | min: 1 · max: 128 · format: password · Not checked against R15 here, so old passwords still work |
| `device_name` | string | — | max: 80 |

**Response 200:** Signed in

```json
{
  "access_token": "string",
  "token_type": "string",
  "expires_in": 900,
  "refresh_token": "string",
  "refresh_expires_in": 2592000,
  "user": {
    "id": 1,
    "full_name": "منى حسن",
    "mobile_number": "+201012345678",
    "role": "string",
    "company_id": null
  }
}
```

**Response 401:** Wrong number or password

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 403:** Correct password, but the account cannot sign in

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 422:** Invalid fields

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 429:** Too many attempts

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

---

### POST `/auth/refresh` 🔓

**Swap a refresh token for a new pair (R12)**

Each refresh token works once. Using an old one again means it was copied, so the server cancels the whole session of that device. Exception: within 30 seconds of a rotation, the old token returns the same new pair again, so a reply lost on a bad connection does not sign the user out.

**Request:**

```json
{
  "refresh_token": "string"
}
```

| Field | Type | Required | Rules |
|---|---|---|---|
| `refresh_token` | string | ✅ | min: 1 · max: 512 |

**Response 200:** New access and refresh tokens

```json
{
  "access_token": "string",
  "token_type": "string",
  "expires_in": 900,
  "refresh_token": "string",
  "refresh_expires_in": 2592000,
  "user": {
    "id": 1,
    "full_name": "منى حسن",
    "mobile_number": "+201012345678",
    "role": "string",
    "company_id": null
  }
}
```

**Response 401:** Refresh token unknown, expired, revoked or reused

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 403:** The account is suspended (R16)

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 429:** Too many attempts

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

---

### POST `/auth/logout` 🔓

**Sign out this device only (R13)**

Public on purpose: the refresh token in the body is the credential, so signing out works even after the access token expired, and nothing is refreshed first. The server revokes that token and every token rotated from it on this device.

**Request:**

```json
{
  "refresh_token": "string"
}
```

| Field | Type | Required | Rules |
|---|---|---|---|
| `refresh_token` | string | ✅ | min: 1 · max: 512 |

**Response 204:** Signed out, also when the token was already unknown or revoked. The app clears its tokens even if this call fails

---

### GET `/auth/me` 🔓

**The signed-in user, used when the app opens**

**Response 200:** Current user

```json
{
  "id": 1,
  "full_name": "منى حسن",
  "mobile_number": "+201012345678",
  "role": "string",
  "company_id": null
}
```

**Response 401:** No valid access token

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 403:** The account is suspended (R16)

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

---

### PUT `/auth/password` 🔓

**Change the password (R3, R15)**

Revokes every refresh token of the user except this device's, so a device that may have been compromised is signed out. Wrong current passwords count toward the same limits as login.

**Request:**

```json
{
  "current_password": "string",
  "new_password": "Markob2026"
}
```

| Field | Type | Required | Rules |
|---|---|---|---|
| `current_password` | string | ✅ | min: 1 · max: 128 · format: password |
| `new_password` | string | ✅ | pattern: `^(?=.*[A-Za-z\u0621-\u064A])(?=.*[0-9\u0660-\u0669]).+$` · min: 8 · max: 128 · format: password · At least 8 characters with at least one letter and one digit (R15). Never logged |

**Response 204:** Changed

**Response 401:** No valid access token

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 403:** The account is suspended (R16)

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 422:** Wrong current password or weak new one

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 429:** Too many attempts

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

---

### DELETE `/auth/account` 🔓

**Delete the account after confirming the password (R23)**

Closes the account, removes personal data, keeps past bookings without the name, and cancels every session. Wrong passwords count toward the same limits as login.

**Request:**

```json
{
  "password": "string"
}
```

| Field | Type | Required | Rules |
|---|---|---|---|
| `password` | string | ✅ | min: 1 · max: 128 · format: password |

**Response 204:** Deleted

**Response 401:** No valid access token

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 422:** Wrong password

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

**Response 429:** Too many attempts

```json
{
  "code": "string",
  "message": "string",
  "fields": {},
  "rejection_reason": "string"
}
```

---

### GET `/governorates` 🔒

**Every governorate with its centers, names in one language (Locations feature)**

Read-only. Governorates and centers are added and edited directly in the database, never through the API.

**Headers:**

| Header | Value |
|---|---|
| `Authorization` | `Bearer <access_token>` |
| `Accept-Language` | `ar` or `en`. Anything else, or no header, means `ar` |

**Response 200:** governorates sorted by name, and the centers inside each one sorted by name. The `id`s are the same in both languages.

`Accept-Language: ar`
```json
[
  {
    "id": 1,
    "name": "القاهرة",
    "centers": [
      { "id": 1, "name": "حلوان" },
      { "id": 2, "name": "مدينة نصر" }
    ]
  }
]
```

`Accept-Language: en`
```json
[
  {
    "id": 1,
    "name": "Cairo",
    "centers": [
      { "id": 1, "name": "Helwan" },
      { "id": 2, "name": "Nasr City" }
    ]
  }
]
```

A governorate with no centers yet comes with `"centers": []`.

**Errors:** `401 UNAUTHENTICATED`, `403 ACCOUNT_SUSPENDED` (same as `GET /auth/me`).

**SQL sketch:**
```sql
SELECT g.governorate_id, g.governorate_name_en, c.center_id, c.center_name_en
FROM GOVERNORATES g
LEFT JOIN CENTERS c ON c.governorate_id = g.governorate_id
ORDER BY g.governorate_name_en, c.center_name_en;
```

---

## Database changes needed

The current database design (in `docs/Database.md`) needs these additions:

| Change | Why |
|---|---|
| Add `company_status` to `COMPANIES` (PENDING, APPROVED, REJECTED) | Company approval flow |
| Add `rejection_reason` to `COMPANIES` | Show the admin why their application was rejected |
| Add `reviewed_by` and `reviewed_at` to `COMPANIES` | Audit trail |
| Add `phone_verified_at` to `USERS` (nullable) | Future phone verification |
| Add `terms_accepted_at` and `terms_version` to `USERS` | Legal compliance |
| Add `DELETED` to `account_status` values | Account deletion |
| Create `REFRESH_TOKENS` table | Server-side token storage and revocation |
| Replace `governorate_name` with `governorate_name_ar` and `governorate_name_en` in `GOVERNORATES` | Names in the app language |
| Replace `center_name` with `center_name_ar` and `center_name_en` in `CENTERS` | Names in the app language |

#### REFRESH_TOKENS table

```sql
CREATE TABLE REFRESH_TOKENS (
  id           BIGINT PRIMARY KEY AUTO_INCREMENT,
  user_id      INT NOT NULL REFERENCES USERS(id) ON DELETE CASCADE,
  token_hash   VARCHAR(64) NOT NULL UNIQUE,
  device_name  VARCHAR(100),
  expires_at   DATETIME NOT NULL,
  created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  revoked_at   DATETIME NULL,
  INDEX idx_user (user_id),
  INDEX idx_expires (expires_at)
);
```

## Test accounts (mock server)

These accounts exist in the mock server for testing:

| Phone | Role | Status |
|---|---|---|
| +201000000001 | Platform admin | Active |
| +201000000002 | Company admin | Approved |
| +201000000003 | Company admin | Pending |
| +201000000004 | Company admin | Rejected |
| +201000000005 | Customer | Suspended |
| +201000000006 | Driver | Active (login rejected) |

Password for all seed accounts: see `mock_server/lib/store.dart`, constant `seedPassword`.
