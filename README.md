# Markob

A Flutter app for booking intercity trips in Egypt. Arabic and English, light and dark.

## Folder structure

```
Markob/
  app/                Flutter project (Cubit, Clean Architecture)
  api/openapi.json    API contract (OpenAPI 3.0.3)
  mock_server/        Dart mock server for development
  plan.md             Project plan: all features, order, and open decisions
  docs/
    API.md            Backend developer guide (all endpoints with JSON)
    GENERAL.md        Project-wide rules and decisions
    Database.md       Database design (19 tables)
    requirements/     Original requirement documents
    features/<name>/  Feature spec (<NAME>.md) and plan (PLAN.md), split as in docs/Features.pdf
  design/             Offline UI reference (HTML)
```

## Run the app with the mock server

```bash
# 1. Start the mock server
cd mock_server && dart run bin/server.dart &

# 2. Start the contract validator (optional but recommended)
npx @stoplight/prism-cli@5 proxy ../api/openapi.json http://localhost:4011 -p 4010 --errors &

# 3. Run the app
cd ../app && flutter run
```

The app connects to `http://localhost:4010` by default.

## For the backend developer

The backend is built from our **documentation and the API contract**, not from
the GitHub issues. Issues track app-side work; issues labeled `scaffold` are our
throwaway Dart mock + Prism setup, not backend tasks. Read, in order:

- `api/openapi.json` — the API contract. Your backend must match it exactly.
- `docs/API.md` — every endpoint, JSON shape and error code, plus a command to
  verify your backend against the contract automatically.
- `docs/Database.md` — the database schema and rules.
- `docs/GENERAL.md` and `docs/features/<name>/PLAN.md` — the agreed decisions and
  business rules per feature.

`mock_server/` is throwaway development scaffolding that stands in for your
backend; it is removed once the real backend is ready.
