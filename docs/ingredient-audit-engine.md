# Ingredient Audit Engine

## Purpose
Ingredient tracking is an on-demand audit engine for owner review. It provides theoretical usage and remaining estimates and does not enforce live inventory operations.

## Non-goals
- Not stock management.
- Not real-time inventory enforcement.
- Not anomaly/fraud auto-flagging.

## Data Flow
1. POS sends `ORDER_CREATED` events with line items (`items[]`).
2. `MenuItemTrackerMapping` defines ingredient quantity per projected menu item.
3. `IngredientAudit::ConsumptionCalculator` computes expected consumption for a session window:
   - `occurred_at >= start_date`
   - and `occurred_at <= ended_at` when ended.
4. `IngredientAudit::RemainingEstimator` computes:
   - `estimated_remaining = initial_quantity - expected_consumption`

## API Workflow
- Start session: `POST /stores/:store_id/ingredient_audit_sessions`
- View dashboard: `GET /stores/:store_id/ingredient_audit_sessions/:id`
- End session: `PATCH /stores/:store_id/ingredient_audit_sessions/:id`

## Notes
- Sessions are optional and owner-controlled.
- Calculations are synchronous and on demand.
- No background jobs are required.
