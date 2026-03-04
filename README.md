# SpeyPOS Cloud API

Rails API backend for SpeyPOS Cloud. The system ingests append-only events from local POS installs, keeps per-store boundaries, and produces explainable, auditable analytics (no ML).

## Core Principles
- SQLite is the database of record.
- Data is append-only and event-driven; events are immutable once stored.
- The cloud observes/analyzes; it never controls live POS behavior.
- Stores act as tenants; store-defined users and data never cross stores.
- Inventory state is not tracked directly; analytics derive from events + mappings.
- All analytics must be explainable and auditable.

## Domain Model
- Store: tenant boundary with name and timezone.
- StoreUser: store-scoped auth users with roles and hashed passwords.
- EventBatch: sync session (shift close, day close, manual) grouped by business date.
- Event: append-only records with type, payload (JSON), and occurrence time.
- IngredientTracker: owner-defined tracked ingredients with a base unit.
- MenuItemProjection: lightweight POS menu projection for yield mapping.
- MenuItemTrackerMapping: explicit quantity of an ingredient consumed per menu item (append-only).
- IngredientAuditSession: owner-started audit window for a single ingredient tracker with `start_date`, `initial_quantity`, and optional `ended_at`.
- StoreClient: POS credential with per-store API key (digest only), used for ingest-only access.

## Configuration APIs (owner-only, per store)
- `POST/GET /stores/:store_id/ingredient_trackers` create/list trackers with `name` and `base_unit`.
- `POST/GET /stores/:store_id/menu_item_projections` create/list projections with `external_menu_item_id`, `display_name`, and `projection_type` (`menu_item`, `customization`, `topping`).
- `GET /stores/:store_id/menu_item_projections/suggestions` returns candidate projections inferred from recent order events (`items[]` plus `customizations[]` and `toppings[]`), with counts and first/last seen timestamps.
- `POST /stores/:store_id/menu_item_projections/accept_suggestions` bulk-creates missing projections from suggestions; supports `dry_run` (default false) and `overwrite_display_name` (default false). Existing projections are not renamed unless overwrite is true; provenance timestamps are updated.
- `POST/GET /stores/:store_id/menu_item_mappings` create/list mappings between projections and trackers with `quantity`; mappings are append-only and store-scoped.
- `POST/GET/PATCH/DELETE /stores/:store_id/ingredient_audit_sessions` manage owner-driven audit sessions.
- `GET/PATCH /stores/:store_id/settings` manage store-level configuration (owner-only) via structured JSON (`general.currency`, `general.language`, `notifications.telegram.enabled`, `notifications.telegram.chat_id`, `reports.weekly_schedule.day_of_week`, `reports.weekly_schedule.time`); PATCH merges provided keys and rejects unknown keys.

## Reporting & Dashboard APIs
- `GET /api/v1/stores/:store_id/reports/weekly_sales_reports` list weekly summaries.
- `GET /api/v1/stores/:store_id/reports/weekly_sales_reports/:id` show a weekly summary with top/bottom/unsold items.
- `POST /api/v1/stores/:store_id/reports/weekly_sales_reports/trigger` manually generate a weekly report (owner-only, optional `week_start_date=YYYY-MM-DD` Monday).
- `GET /api/v1/stores/:store_id/dashboard/sales?start_date=YYYY-MM-DD&end_date=YYYY-MM-DD` returns totals, daily trend, top items, and unsold items.
- Weekly report generation is idempotent per `(store_id, week_start_date)` and uses store timezone (Monday–Sunday business week).
- Default weekly report schedule is Sunday at 09:00 store local time and can be changed via `reports.weekly_schedule` in store settings.
- Daily sales summaries are incrementally refreshed from `ORDER_CREATED` ingest events.

Event types supported: ORDER_CREATED, SHIFT_CLOSED.

## Ingredient Tracking (On-Demand Audit)
- Ingredient tracking is an **on-demand ingredient audit system**.
- It is **not** stock management.
- It does **not** enforce staff workflow.
- It does **not** auto-flag fraud or generate anomaly flags.
- Audit sessions are optional and owner-controlled.

Audit formula:
- `expected_consumption = sum(consumption_entry.quantity * mapping.quantity)` from `ORDER_CREATED` event items, customizations, toppings, and `menu_item_tracker_mappings`.
- `estimated_remaining = initial_quantity - expected_consumption`.

All calculations are computed on demand. The system is observational, not authoritative.

## Authentication
- Users (owners/managers) authenticate via JWT set in an HttpOnly cookie; store membership gates access.
- POS clients authenticate with a per-store API key via `X-Api-Key`; keys are stored as SHA256 digests and can be rotated, immediately revoking the prior key.
- POS store discovery: `POST /pos/handshake` accepts only the `X-Api-Key`, returns store metadata (id, name, timezone) plus store_client metadata (id, linked_at, last_seen_at); POS devices should cache the returned store id for subsequent ingest calls.

## Frontend API Primer
- All responses are wrapped: `data` + `meta` with `request_id`; errors return `{ errors: [{ code, message, details? }], meta }`.
- Pagination meta: `page`, `per_page`, `count`, `total`, `total_pages`, optional `next_page`/`prev_page`; defaults to page 1, `per_page` 50 (max 200).
- Role hints: auth-protected endpoints include `meta.required_role` and `meta.allowed_actions` so the UI can show/hide affordances.
- Auth for browsers: send `Authorization: Bearer <token>` or rely on the `auth_token` HttpOnly cookie; both are accepted server-side.
- Store client APIs still use `X-Api-Key`; users must match the store in scope.
- Examples for mocking are in `docs/examples/` (auth login, store show, paginated event batches, validation error).

## POS Ingestion Endpoints
- POS handshake (POS API key only): `POST /pos/handshake` returns store metadata so clients can cache the cloud store id; rejected if the key is invalid or revoked.
- Store clients (owner-only management):
	- `POST /stores/:store_id/clients` create a client and return the plaintext API key once.
	- `GET /stores/:store_id/clients` and `GET /stores/:store_id/clients/:id` list/show clients (no digests exposed).
	- `POST /stores/:store_id/clients/:id/rotate` rotates the key and returns the new plaintext key; old key stops working immediately.
- Event ingestion (POS API key or store member JWT):
	- `POST /stores/:store_id/event_batches` create a batch with `business_date` and `source` (shift_close, day_close, manual).
	- `POST /stores/:store_id/event_batches/:event_batch_id/events` append events with `event_type`, `payload` (JSON), and `occurred_at` (UTC).
	- `GET /stores/:store_id/event_batches` and `GET /stores/:store_id/event_batches/:id` provide batch summaries (include events on show) for the same store only.

## Getting Started
1) Install Ruby (see .ruby-version), bundler, and SQLite.
2) Install gems: `bundle install`.
3) Set up the database: `bin/rails db:prepare` (creates and migrates SQLite DBs).
4) Run the test suite: `bin/rails test`.

## Deployment (GitHub Actions → GHCR → Ubuntu EC2)
This repo uses [deploy-ec2.yml](.github/workflows/deploy-ec2.yml) to build and deploy the container.

### 1) One-time setup on Ubuntu EC2
- Install Docker and ensure your SSH user can run Docker commands.
- Ensure an application `.env` file exists on the EC2 host in the SSH user's home directory (the workflow runs `docker run --env-file .env ...`).
- Open inbound TCP port `3000` in the EC2 security group (or put Nginx/ALB in front and map accordingly).

### 2) Configure GitHub Secrets
- `EC2_HOST`: Public IPv4 or DNS of the EC2 instance.
- `EC2_USER`: SSH username on Ubuntu (often `ubuntu`).
- `EC2_SSH_KEY`: Private SSH key used by Actions.

No extra GHCR secret is required in the current workflow because it uses:
- `github.actor` as GHCR username
- `secrets.GITHUB_TOKEN` for GHCR push/pull authentication

### 3) Configure GitHub Variables (optional)
- None used by the current workflow.

### 4) Trigger deploy
- Push to `production` branch.
- Workflow runs only when changed files include one of:
  - `.github/workflows/deploy-ec2.yml`
  - `app/**`, `config/**`, `db/**`, `lib/**`
  - `Dockerfile`, `Gemfile`, `Gemfile.lock`
- Workflow steps:
	1. Build `linux/amd64` image.
	2. Push image to GHCR as `ghcr.io/<owner>/<repo>:<sha>`.
	3. SSH into EC2 and run:
	   - `docker login ghcr.io -u <github-actor> -p <github-token>`
	   - `docker pull ghcr.io/<owner>/<repo>:<sha>`
	   - replace container `speypos-cloud`
	   - `docker run -d --name speypos-cloud --env-file .env -p 3000:3000 ghcr.io/<owner>/<repo>:<sha>`
	   - `docker system prune -f`

## Notifications
- Notification settings are store-owned configuration values.
- Set `TELEGRAM_BOT_TOKEN` to enable Telegram weekly report delivery.

## Notes and Constraints
- Event and mapping records are append-only at the model level to protect auditability.
- Mapping changes should be made by adding new mappings rather than updating existing ones.
- Menu items are projections only; orders/payments are not modeled as tables.
