# SmartExpense

SmartExpense is a Flutter expense tracker with a FastAPI service for accounts, expense records, monthly budgets, analytics, receipt OCR, and an optional AI assistant. It is designed as an independent portfolio project with a synthetic demo mode that does not require a paid AI key.

> **Demo data is synthetic.** The in-app demo assistant is explicitly labeled as a local mock and does not represent live AI analysis.

## Features

- Email registration and login, JWT access tokens, one-time rotating refresh tokens, and account deletion.
- Add, edit, delete, search, and filter expense records in Moroccan dirhams (MAD).
- Dashboard with monthly totals, weekly activity, category breakdowns, recent activity, and a spending summary.
- Monthly total and category budgets with in-app 80% and over-limit indicators.
- Receipt photo capture or gallery import, image validation, OCR, category suggestion, and editable review before saving.
- Chat interface for expense questions. The local demo response is deterministic and labeled. The optional OpenAI integration sends only per-user monthly category aggregates to the API provider.
- CSV export and a shareable PDF expense report.
- English, French, and Arabic locale selection, right-to-left layout for Arabic, and light/dark themes.
- Docker Compose development stack with PostgreSQL, FastAPI, Alembic, and Nginx.

## Design reference

The UI adapts the verified Flutter design system in `Desktop/Djaj-NEST/frontend` without modifying that project. The source declares primary `#9ACD00` and background `#F0F2F5`; the `#6FAF4D` and `#F5F5F5` values mentioned in the original brief are not the values in that source. SmartExpense uses the verified palette, 18 dp rounded controls, Material 3 surfaces, and IBM Plex Sans Arabic. The font files and OFL license are included under `frontend/assets/fonts/` for offline rendering.

## Architecture

```mermaid
flowchart LR
  subgraph Mobile[Flutter mobile app]
    UI[Views and widgets]
    VM[Provider view models]
    Repo[Repositories]
    Secure[Secure token storage]
    UI --> VM --> Repo
    Repo -->|Dio REST| API
    VM --> Secure
  end

  subgraph Service[Docker Compose services]
    Nginx[Nginx gateway]
    API[FastAPI REST API]
    DB[(PostgreSQL)]
    OCR[Tesseract OCR and mock extractor]
    AI[Optional OpenAI provider]
    Nginx --> API
    API --> DB
    API --> OCR
    API -. server-side key only .-> AI
  end
  Repo --> Nginx
```

### Project structure

```text
frontend/                 Flutter application, Android and iOS projects
  lib/core/               API client, theme, localization, settings
  lib/features/           auth, dashboard, expenses, scanner, budgets, assistant, settings
  test/                   Flutter unit and widget tests
  integration_test/       Expense creation flow
backend/
  app/api/routes/         Auth, expense/analytics, budget, receipt/assistant endpoints
  app/core/               Configuration, database, JWT/password security
  app/models/             SQLAlchemy entities
  app/services/            OCR and AI provider boundary
  migrations/             Alembic schema history
  tests/                  API, ownership, auth, budget, and receipt tests
nginx/                    API gateway configuration
.github/workflows/        Flutter, backend, and Compose CI checks
```

The Flutter app follows MVVM: widgets render state and forward user intent, Provider view models own presentation state, and repositories separate the synthetic demo source from the REST API. The backend keeps request schemas, database entities, auth dependencies, and AI services separate.

### Data model

```mermaid
erDiagram
  USERS ||--o{ EXPENSES : owns
  USERS ||--o{ BUDGETS : sets
  USERS ||--o{ REFRESH_TOKENS : receives
  USERS {
    string id PK
    string email UK
    string password_hash
    string currency
  }
  EXPENSES {
    string id PK
    string user_id FK
    string category
    decimal amount
    date date
    json receipt_items
  }
  BUDGETS {
    string id PK
    string user_id FK
    string category
    decimal amount
    date period
  }
  REFRESH_TOKENS {
    string jti PK
    string user_id FK
    datetime expires_at
    boolean revoked
  }
```

## Screenshots

App screenshots are not included yet. The Android expense creation flow passes in the integration test; capture product screens from a normal app run before adding them here. The repository does not use generated mockups as product screenshots. See [`screenshots/README.md`](screenshots/README.md) for the capture location.

## Requirements

- Flutter stable with Dart 3.12 or newer (the source was prepared against Flutter 3.50.1 / Dart 3.14.0).
- Python 3.12 for the API.
- Docker Desktop with the Compose plugin for the full local stack.
- Android Studio and an Android SDK to build or run Android. iOS builds require macOS and Xcode.

## Quick start with Docker

1. Copy `.env.example` to `.env` and replace `JWT_SECRET` and `POSTGRES_PASSWORD` with local values.
2. Start the services:

   ```bash
   docker compose up --build
   ```

3. Open API docs at `http://localhost:8080/docs` and health at `http://localhost:8080/health`.
4. Run the mobile app against the Docker API. For the Android emulator:

   ```bash
   cd frontend
   flutter pub get
   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1
   ```

   For the iOS simulator use `http://127.0.0.1:8080/api/v1`; for a physical phone use the development machine’s LAN address. Keep `.env` private. The default AI provider is `mock`, so Docker does not need an AI API key.

The backend seeds a local synthetic account when `DEMO_MODE=true`. Its defaults are `demo@smartexpense.local` and `Demo-Only-Change-Me`; both can be changed with environment variables. This is a local demo account only. The Flutter sign-in screen also provides an offline synthetic demo that does not call the API.

## Run the API without Docker

From `backend/`:

```bash
python -m venv .venv
# Windows PowerShell: .\.venv\Scripts\Activate.ps1
# macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
python -m uvicorn app.main:app --reload
```

The development default is SQLite at `backend/smartexpense.db`. Tables are created automatically in development. Set `DATABASE_URL`, `JWT_SECRET`, and other options through environment variables or a private `.env` file. Do not set `AUTO_CREATE_TABLES=true` in production; apply Alembic migrations instead.

## Environment variables

| Variable | Purpose | Default |
| --- | --- | --- |
| `DATABASE_URL` | SQLAlchemy database connection | SQLite development file |
| `JWT_SECRET` | Signs access and refresh tokens | Development placeholder; replace it |
| `ACCESS_TOKEN_MINUTES` | Access token lifetime | 20 |
| `REFRESH_TOKEN_DAYS` | Rotating refresh token lifetime | 14 |
| `CORS_ORIGINS` | Comma-separated allowed browser origins | localhost development origins |
| `DEMO_MODE` | Seed the synthetic server demo account | `true` |
| `DEMO_EMAIL`, `DEMO_PASSWORD` | Synthetic server demo credentials | See `.env.example` |
| `AI_PROVIDER` | `mock` or `openai` | `mock` |
| `OPENAI_API_KEY` | Optional server-side AI key | Empty |
| `OPENAI_MODEL` | Model used only when the provider is `openai` | `gpt-4o-mini` |
| `MAX_RECEIPT_BYTES` | Upload ceiling | 8 MiB |
| `AUTO_CREATE_TABLES` | Create tables automatically for local development | `true` |

The mobile app never stores or receives an AI provider key. Configure a real provider only on the backend. When enabled, the assistant sends monthly category totals for the authenticated account, not the full expense ledger.

## API overview

All business routes are under `/api/v1`. Swagger UI is available at `/docs`.

| Area | Routes |
| --- | --- |
| Auth | `POST /auth/register`, `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `GET /auth/me`, `DELETE /auth/me` |
| Expenses | `GET /expenses`, `POST /expenses`, `GET /expenses/{id}`, `PUT /expenses/{id}`, `DELETE /expenses/{id}` |
| Analytics | `GET /analytics/summary` |
| Budgets | `GET /budgets`, `POST /budgets` (upsert by category and month), `PUT /budgets/{id}`, `DELETE /budgets/{id}` |
| Receipts and assistant | `POST /receipts/scan` (multipart image), `POST /assistant/chat` |

Protected routes require `Authorization: Bearer <access_token>`. Expense and budget lookups always include the authenticated user ID in the database query. Refresh tokens are recorded server-side, revoked on use, and rotated when refreshed.

## AI and receipt workflow

1. The mobile client selects a JPEG, PNG, or WebP image and uploads it over the authenticated API.
2. The server checks MIME, image signature, and the 8 MiB size limit; it does not persist the uploaded image.
3. Tesseract extracts text. The mock provider parses a best-effort merchant, total, item lines, and category. It is labeled `mock` in the response.
4. If `AI_PROVIDER=openai` and `OPENAI_API_KEY` are set, extraction can use the configured model. Receipt text is marked untrusted in the prompt, and the model is told to extract facts only.
5. The app presents editable merchant, amount, and category fields. Nothing is saved until the user confirms.

The mock receipt parser is heuristic and can return incomplete information. OCR language data (`eng` and `fra`) is installed in the container. The user must review extracted values.

## Tests and checks

```bash
# Flutter, from frontend/
flutter pub get
dart format lib test integration_test
flutter analyze
flutter test

# Integration flow (requires an available emulator/device)
flutter test integration_test

# Android release APK
flutter build apk --release

# Backend, from backend/
pip install -r requirements.txt
pytest -q

# Compose configuration, from repository root
docker compose config --quiet
```

GitHub Actions runs backend tests, Flutter format/analyze/widget tests, and Compose configuration validation. The Android release build completed locally; it produced `frontend/build/app/outputs/flutter-apk/app-release.apk` (about 55 MB). The generated Flutter template signs it with a debug key, so configure an upload key before distribution. Building iOS requires macOS/Xcode.

## Security and privacy

- Passwords are hashed with Argon2; JWT secrets and OpenAI keys stay on the backend.
- Access tokens are short-lived. Refresh tokens are rotated and can be revoked.
- Resource queries scope reads and writes by authenticated user ID.
- Auth, assistant, and receipt endpoints are rate limited.
- Receipt image size, MIME, and signature are checked. Receipt files are processed in memory and are not stored.
- AI receipt text is treated as untrusted input. AI output is presented as a suggestion and must be reviewed.
- Set `DEMO_MODE=false`, remove demo credentials, use a random secret, restrict CORS, and terminate TLS before production deployment.
- AI observations are for personal tracking and are not professional financial advice.

## Known limitations

- The receipt parser is best-effort and does not guarantee line-item or tax accuracy. Real AI extraction requires a configured backend provider.
- The offline demo keeps expense edits in memory for that app session; API-backed accounts persist them in PostgreSQL/SQLite.
- Budget records are persisted locally in the offline demo; push notifications are not configured.
- Language coverage includes the core interface; some explanatory and report text remains English.
- Currency is currently MAD. Conversion and exchange-rate handling are not implemented.
- Account profile editing and production push notification delivery are not included in this MVP.
- The local Android release APK uses the debug signing key; configure a private upload key before distributing it.

## Future improvements

- Add automated OpenAI integration tests with a mocked provider and richer receipt-line confidence scores.
- Add offline persistence/synchronization for demo and draft expenses.
- Add per-category budget management to the mobile REST client and notification delivery.
- Add month-over-month charts, currency conversion, and editable profile preferences.
- Capture device screenshots and add an Android/iOS release pipeline with signing secrets managed by CI.

## License

MIT. See [`LICENSE`](LICENSE).
#   S m a r t E x p e n s e  
 #   S m a r t e x p e n s e  
 #   S m a r t e x p e n s e  
 