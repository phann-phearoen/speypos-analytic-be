# Graph Report - .  (2026-08-07)

## Corpus Check
- 192 files · ~87,639 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 651 nodes · 806 edges · 100 communities (33 shown, 67 thin omitted)
- Extraction: 87% EXTRACTED · 13% INFERRED · 0% AMBIGUOUS · INFERRED: 103 edges (avg confidence: 0.82)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- [[_COMMUNITY_Sales Weekly|Sales Weekly]]
- [[_COMMUNITY_Key Owner|Key Owner]]
- [[_COMMUNITY_Down Sales|Down Sales]]
- [[_COMMUNITY_Authenticate Auth|Authenticate Auth]]
- [[_COMMUNITY_Sales Initialize|Sales Initialize]]
- [[_COMMUNITY_Records Ingredient|Records Ingredient]]
- [[_COMMUNITY_Validate Telegram|Validate Telegram]]
- [[_COMMUNITY_Candidates Add|Candidates Add]]
- [[_COMMUNITY_Projection Pagination|Projection Pagination]]
- [[_COMMUNITY_Consumption Add|Consumption Add]]
- [[_COMMUNITY_Render Sales|Render Sales]]
- [[_COMMUNITY_Payload Week|Payload Week]]
- [[_COMMUNITY_Audit Session|Audit Session]]
- [[_COMMUNITY_Mapping Tracker|Mapping Tracker]]
- [[_COMMUNITY_Client Require|Client Require]]
- [[_COMMUNITY_Authorization Authorize|Authorization Authorize]]
- [[_COMMUNITY_Batch Payload|Batch Payload]]
- [[_COMMUNITY_Numeric Payload|Numeric Payload]]
- [[_COMMUNITY_Step Weekly|Step Weekly]]
- [[_COMMUNITY_Ghcr Deployment|Ghcr Deployment]]
- [[_COMMUNITY_Integrationtest Clients|Integrationtest Clients]]
- [[_COMMUNITY_Pack Events|Pack Events]]
- [[_COMMUNITY_Tracker Set|Tracker Set]]
- [[_COMMUNITY_Sales Window|Sales Window]]
- [[_COMMUNITY_Payload Set|Payload Set]]
- [[_COMMUNITY_Telegram Format|Telegram Format]]
- [[_COMMUNITY_Setting Storesettingscontroller|Setting Storesettingscontroller]]
- [[_COMMUNITY_Storeuserscontroller Create|Storeuserscontroller Create]]
- [[_COMMUNITY_Remaining Estimator|Remaining Estimator]]
- [[_COMMUNITY_Solid Cable|Solid Cable]]
- [[_COMMUNITY_Error Authentication|Error Authentication]]
- [[_COMMUNITY_Allow Owners|Allow Owners]]
- [[_COMMUNITY_Request Logger|Request Logger]]
- [[_COMMUNITY_Storeuserscontrollertest Create|Storeuserscontrollertest Create]]
- [[_COMMUNITY_Stores Storescontrollertest|Stores Storescontrollertest]]
- [[_COMMUNITY_English Hello|English Hello]]
- [[_COMMUNITY_Create Stores|Create Stores]]
- [[_COMMUNITY_Create Createstoreusers|Create Createstoreusers]]
- [[_COMMUNITY_Create Batches|Create Batches]]
- [[_COMMUNITY_Create Events|Create Events]]
- [[_COMMUNITY_Create Ingredient|Create Ingredient]]
- [[_COMMUNITY_Create Projections|Create Projections]]
- [[_COMMUNITY_Create Tracker|Create Tracker]]
- [[_COMMUNITY_Create Inventory|Create Inventory]]
- [[_COMMUNITY_Create Anomaly|Create Anomaly]]
- [[_COMMUNITY_Create Clients|Create Clients]]
- [[_COMMUNITY_Remove Legacy|Remove Legacy]]
- [[_COMMUNITY_Add Unique|Add Unique]]
- [[_COMMUNITY_Add Indexes|Add Indexes]]
- [[_COMMUNITY_Create Anomaly|Create Anomaly]]
- [[_COMMUNITY_Add Acknowledged|Add Acknowledged]]
- [[_COMMUNITY_Add Linked|Add Linked]]
- [[_COMMUNITY_Add Provenance|Add Provenance]]
- [[_COMMUNITY_Create Inventory|Create Inventory]]
- [[_COMMUNITY_Add Ingredient|Add Ingredient]]
- [[_COMMUNITY_Create Notification|Create Notification]]
- [[_COMMUNITY_Create Ingredient|Create Ingredient]]
- [[_COMMUNITY_Add Audit|Add Audit]]
- [[_COMMUNITY_Remove Last|Remove Last]]
- [[_COMMUNITY_Drop Anomaly|Drop Anomaly]]
- [[_COMMUNITY_Create Weekly|Create Weekly]]
- [[_COMMUNITY_Create Weekly|Create Weekly]]
- [[_COMMUNITY_Create Daily|Create Daily]]
- [[_COMMUNITY_Cleanup Duplicate|Cleanup Duplicate]]
- [[_COMMUNITY_Remove Inventory|Remove Inventory]]
- [[_COMMUNITY_Add Projection|Add Projection]]
- [[_COMMUNITY_Dashboard Sales|Dashboard Sales]]
- [[_COMMUNITY_Weekly Sales|Weekly Sales]]
- [[_COMMUNITY_Auth Authcontrollertest|Auth Authcontrollertest]]
- [[_COMMUNITY_Batches Eventbatchescontrollertest|Batches Eventbatchescontrollertest]]
- [[_COMMUNITY_Events Eventscontrollertest|Events Eventscontrollertest]]
- [[_COMMUNITY_Ingest Burst|Ingest Burst]]
- [[_COMMUNITY_Ingredient Audit|Ingredient Audit]]
- [[_COMMUNITY_Ingredient Trackers|Ingredient Trackers]]
- [[_COMMUNITY_Projections Menuitemprojectionscontrollertest|Projections Menuitemprojectionscontrollertest]]
- [[_COMMUNITY_Tracker Mappings|Tracker Mappings]]
- [[_COMMUNITY_Clients Storeclientscontrollertest|Clients Storeclientscontrollertest]]
- [[_COMMUNITY_General Cluster|General Cluster]]
- [[_COMMUNITY_Recurring Schedule|Recurring Schedule]]
- [[_COMMUNITY_Checklist Project|Checklist Project]]
- [[_COMMUNITY_Robots Exclusion|Robots Exclusion]]
- [[_COMMUNITY_Bundler Audit|Bundler Audit]]

## God Nodes (most connected - your core abstractions)
1. `render_success()` - 42 edges
2. `StoreSetting` - 23 edges
3. `render_error()` - 21 edges
4. `TestCase` - 20 edges
5. `ApplicationController` - 19 edges
6. `MenuItemProjectionSuggester` - 17 edges
7. `ApplicationRecord` - 16 edges
8. `ConsumptionCalculator` - 15 edges
9. `MenuItemProjectionsController` - 14 edges
10. `WeeklySalesReportsController` - 13 edges

## Surprising Connections (you probably didn't know these)
- `Deployment Secrets Contract` --conceptually_related_to--> `Deploy to VPS Job`  [AMBIGUOUS]
  README.md → .github/workflows/deploy-ec2.yml
- `render_forbidden()` --calls--> `render_error()`  [INFERRED]
  app/controllers/concerns/authentication.rb → app/controllers/concerns/api_response.rb
- `render_unauthorized()` --calls--> `render_error()`  [INFERRED]
  app/controllers/concerns/authentication.rb → app/controllers/concerns/api_response.rb
- `Recurring Job Schedule` --conceptually_related_to--> `Weekly Reporting Schema`  [INFERRED]
  config/recurring.yml → docs/openapi.yml
- `Deep-Merge Update Semantics` --shares_data_with--> `Store Settings Fixture Examples`  [INFERRED]
  docs/store-settings.yml → test/fixtures/store_settings.yml

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Store Tenancy Contract Group** — docs_frontend_blueprint_store_scoped_api_contract, docs_openapi_core_api_surface, docs_pos_client_link_append_only_ingestion_contract, test_fixtures_stores_store_records, test_fixtures_store_users_store_role_memberships [INFERRED 0.85]
- **Ingredient Audit Computation Group** — docs_ingredient_audit_engine_consumption_calculation_flow, docs_openapi_event_contract_schema, test_fixtures_events_order_and_shift_events, test_fixtures_menu_item_tracker_mappings_projection_to_ingredient_mappings, test_fixtures_ingredient_audit_sessions_audit_session_records [EXTRACTED 1.00]
- **Weekly Reporting Delivery Group** — config_recurring_periodic_job_schedule, docs_openapi_weekly_reporting_schema, docs_store_settings_strict_json_settings_system, test_fixtures_store_settings_store_settings_examples [INFERRED 0.85]
- **Build Push and Deploy Container Flow** — github_workflows_deploy_ec2_deploy_workflow, github_workflows_deploy_ec2_build_and_push_job, github_workflows_deploy_ec2_deploy_job, github_workflows_deploy_ec2_ghcr_latest_image [EXTRACTED 1.00]

## Communities (100 total, 67 thin omitted)

### Community 0 - "Sales Weekly"
Cohesion: 0.04
Nodes (21): GenerateWeeklySalesReportJobTest, DailySalesSummaryTest, EventBatchTest, EventTest, IngredientAuditSessionTest, IngredientTrackerTest, MenuItemProjectionTest, MenuItemTrackerMappingTest (+13 more)

### Community 1 - "Key Owner"
Cohesion: 0.06
Nodes (12): ApplicationRecord, DailySalesSummary, EventBatch, IngredientAuditSession, IngredientTracker, MenuItemProjection, digest(), StoreClient (+4 more)

### Community 2 - "Down Sales"
Cohesion: 0.07
Nodes (14): ApplicationJob, GenerateWeeklySalesReportJob, RefreshDailySalesSummaryJob, ApplicationMailer, Base, CreateUsersAndRefactorStoreUsers, MigrationStoreUser, MigrationUser (+6 more)

### Community 3 - "Authenticate Auth"
Cohesion: 0.10
Nodes (12): AuthController, authenticate_ingest_actor!(), authenticate_store_client!(), authenticate_store_client_by_key!(), authenticate_user!(), clear_auth_cookie!(), render_forbidden(), render_unauthorized() (+4 more)

### Community 4 - "Sales Initialize"
Cohesion: 0.11
Nodes (3): DailySalesSummaryUpserter, SalesAggregation, WeeklySalesReportGenerator

### Community 5 - "Records Ingredient"
Cohesion: 0.11
Nodes (24): On-Demand Ingredient Audit Model, Store-Scoped API Contract, Consumption Calculation Flow, Non-Enforcement Audit Design, Deterministic Append-Only Projectioning, Projection Suggestion Flow, Core API Surface, Event Contract Schema (+16 more)

### Community 8 - "Projection Pagination"
Cohesion: 0.18
Nodes (5): normalized_page(), normalized_per_page(), paginate(), pagination_meta(), MenuItemProjectionsController

### Community 10 - "Render Sales"
Cohesion: 0.18
Nodes (5): API, SalesController, ApplicationController, render_error(), request_meta()

### Community 15 - "Authorization Authorize"
Cohesion: 0.25
Nodes (3): authorize_store!(), require_store_member!(), StoresController

### Community 18 - "Step Weekly"
Cohesion: 0.18
Nodes (11): Weekly Bundler Dependency Updates, Weekly GitHub Actions Dependency Updates, Brakeman Security Scan Step, Bundler Audit Step, CI Workflow, lint Job, Rails Test Step, RuboCop Lint Step (+3 more)

### Community 19 - "Ghcr Deployment"
Cohesion: 0.24
Nodes (11): Build and Push GHCR Image Job, Deploy to VPS Job, Deploy to EC2 Workflow, GHCR latest Container Image, Password-Based SSH Deployment, Append-Only Event-Driven Architecture, Deployment Secrets Contract, Explainable and Auditable Analytics (+3 more)

### Community 20 - "Integrationtest Clients"
Cohesion: 0.18
Nodes (6): IntegrationTest, StoreClientsControllerTest, StoreUsersControllerTest, StoresControllerTest, PosHandshakesControllerTest, StoreSettingsControllerTest

### Community 29 - "Solid Cable"
Cohesion: 0.33
Nodes (6): Solid Cable Production Adapter, Environment Scoped Cache Store, SQLite Multi-Database Layout, Kamal Runtime Topology, Solid Queue Worker Plan, Manual Disaster Recovery Runbook

### Community 30 - "Error Authentication"
Cohesion: 0.40
Nodes (3): AuthenticationError, AuthorizationError, StandardError

### Community 35 - "English Hello"
Cohesion: 0.67
Nodes (3): English hello Translation Key, Rails Internationalization Guide, Rails I18n Usage Documentation

## Ambiguous Edges - Review These
- `Non-Enforcement Audit Design` → `Append-Only Ingestion Contract`  [AMBIGUOUS]
  docs/pos-client-link.yml · relation: conceptually_related_to
- `Deploy to VPS Job` → `Deployment Secrets Contract`  [AMBIGUOUS]
  README.md · relation: conceptually_related_to

## Knowledge Gaps
- **22 isolated node(s):** `Bundler Audit Ignore Policy`, `Solid Cable Production Adapter`, `Environment Scoped Cache Store`, `Solid Queue Worker Plan`, `Recurring Job Schedule` (+17 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **67 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **What is the exact relationship between `Non-Enforcement Audit Design` and `Append-Only Ingestion Contract`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._
- **What is the exact relationship between `Deploy to VPS Job` and `Deployment Secrets Contract`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._
- **Why does `ApplicationRecord` connect `Key Owner` to `Down Sales`, `Authenticate Auth`, `Validate Telegram`, `Mapping Tracker`, `Numeric Payload`?**
  _High betweenness centrality (0.106) - this node is a cross-community bridge._
- **Why does `render_success()` connect `Tracker Set` to `Authenticate Auth`, `Projection Pagination`, `Render Sales`, `Payload Week`, `Audit Session`, `Mapping Tracker`, `Client Require`, `Authorization Authorize`, `Batch Payload`, `Payload Set`, `Setting Storesettingscontroller`, `Storeuserscontroller Create`?**
  _High betweenness centrality (0.088) - this node is a cross-community bridge._
- **Why does `ApplicationController` connect `Render Sales` to `Authenticate Auth`, `Projection Pagination`, `Payload Week`, `Audit Session`, `Mapping Tracker`, `Client Require`, `Authorization Authorize`, `Batch Payload`, `Tracker Set`, `Payload Set`, `Setting Storesettingscontroller`, `Storeuserscontroller Create`?**
  _High betweenness centrality (0.034) - this node is a cross-community bridge._
- **Are the 40 inferred relationships involving `render_success()` (e.g. with `.index()` and `.index()`) actually correct?**
  _`render_success()` has 40 INFERRED edges - model-reasoned connections that need verification._
- **Are the 19 inferred relationships involving `render_error()` (e.g. with `.index()` and `.trigger()`) actually correct?**
  _`render_error()` has 19 INFERRED edges - model-reasoned connections that need verification._