# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_02_17_131000) do
  create_table "anomaly_flags", force: :cascade do |t|
    t.boolean "acknowledged", default: false, null: false
    t.datetime "acknowledged_at"
    t.integer "anomaly_rule_id", null: false
    t.datetime "created_at", null: false
    t.integer "event_batch_id", null: false
    t.integer "ingredient_tracker_id"
    t.string "message", null: false
    t.integer "store_id", null: false
    t.datetime "triggered_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", null: false
    t.index ["acknowledged"], name: "index_anomaly_flags_on_acknowledged"
    t.index ["anomaly_rule_id"], name: "index_anomaly_flags_on_anomaly_rule_id"
    t.index ["event_batch_id"], name: "index_anomaly_flags_on_event_batch_id"
    t.index ["ingredient_tracker_id"], name: "index_anomaly_flags_on_ingredient_tracker_id"
    t.index ["store_id", "anomaly_rule_id", "event_batch_id"], name: "index_flags_on_store_rule_batch", unique: true
    t.index ["store_id", "anomaly_rule_id", "ingredient_tracker_id"], name: "index_flags_on_store_rule_and_ingredient", unique: true, where: "ingredient_tracker_id IS NOT NULL"
    t.index ["store_id"], name: "index_anomaly_flags_on_store_id"
  end

  create_table "anomaly_rules", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "enabled", default: true, null: false
    t.string "name", null: false
    t.string "rule_type", null: false
    t.integer "store_id", null: false
    t.decimal "threshold_numeric", precision: 12, scale: 4
    t.decimal "threshold_percent", precision: 5, scale: 2
    t.datetime "updated_at", null: false
    t.index ["store_id", "name"], name: "index_anomaly_rules_on_store_and_name", unique: true
    t.index ["store_id", "name"], name: "index_anomaly_rules_on_store_id_and_name", unique: true
    t.index ["store_id"], name: "index_anomaly_rules_on_store_id"
  end

  create_table "event_batches", force: :cascade do |t|
    t.date "business_date", null: false
    t.datetime "created_at", null: false
    t.string "source", null: false
    t.integer "store_id", null: false
    t.datetime "updated_at", null: false
    t.index ["store_id", "business_date"], name: "index_event_batches_on_store_id_and_business_date"
    t.index ["store_id"], name: "index_event_batches_on_store_id"
  end

  create_table "events", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "event_batch_id", null: false
    t.string "event_type", null: false
    t.datetime "occurred_at", null: false
    t.json "payload", default: {}, null: false
    t.integer "store_id", null: false
    t.datetime "updated_at", null: false
    t.index ["event_batch_id"], name: "index_events_on_event_batch_id"
    t.index ["event_type"], name: "index_events_on_event_type"
    t.index ["store_id", "occurred_at"], name: "index_events_on_store_id_and_occurred_at"
    t.index ["store_id"], name: "index_events_on_store_id"
  end

  create_table "ingredient_trackers", force: :cascade do |t|
    t.string "base_unit", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.integer "store_id", null: false
    t.datetime "updated_at", null: false
    t.index ["store_id", "name"], name: "index_ingredient_trackers_on_store_id_and_name", unique: true
    t.index ["store_id", "name"], name: "index_trackers_on_store_and_name", unique: true
    t.index ["store_id"], name: "index_ingredient_trackers_on_store_id"
  end

  create_table "inventory_movements", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "ingredient_tracker_id", null: false
    t.string "movement_type", default: "inflow", null: false
    t.datetime "occurred_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.decimal "quantity", precision: 12, scale: 4, null: false
    t.string "source", default: "manual", null: false
    t.integer "store_id", null: false
    t.datetime "updated_at", null: false
    t.index ["ingredient_tracker_id", "occurred_at"], name: "idx_on_ingredient_tracker_id_occurred_at_087c173c30"
    t.index ["ingredient_tracker_id"], name: "index_inventory_movements_on_ingredient_tracker_id"
    t.index ["store_id", "occurred_at"], name: "index_inventory_movements_on_store_id_and_occurred_at"
    t.index ["store_id"], name: "index_inventory_movements_on_store_id"
  end

  create_table "inventory_yield_configs", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.decimal "expected_output_per_unit", precision: 12, scale: 4, null: false
    t.integer "ingredient_tracker_id", null: false
    t.datetime "updated_at", null: false
    t.index ["ingredient_tracker_id"], name: "index_inventory_yield_configs_on_ingredient_tracker_id"
    t.index ["ingredient_tracker_id"], name: "index_inventory_yield_configs_on_tracker", unique: true
  end

  create_table "menu_item_projections", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "created_from_batch_id"
    t.string "display_name", null: false
    t.string "external_menu_item_id", null: false
    t.datetime "first_seen_at"
    t.datetime "last_seen_at"
    t.integer "store_id", null: false
    t.datetime "updated_at", null: false
    t.index ["created_from_batch_id"], name: "index_menu_item_projections_on_created_from_batch_id"
    t.index ["store_id", "external_menu_item_id"], name: "index_menu_item_projections_on_store_and_external_id", unique: true
    t.index ["store_id", "external_menu_item_id"], name: "index_projections_on_store_and_external_id", unique: true
    t.index ["store_id"], name: "index_menu_item_projections_on_store_id"
  end

  create_table "menu_item_tracker_mappings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "ingredient_tracker_id", null: false
    t.integer "menu_item_projection_id", null: false
    t.decimal "quantity", precision: 12, scale: 4, null: false
    t.datetime "updated_at", null: false
    t.index ["ingredient_tracker_id"], name: "index_menu_item_tracker_mappings_on_ingredient_tracker_id"
    t.index ["menu_item_projection_id", "ingredient_tracker_id"], name: "index_menu_item_tracker_mappings_on_projection_and_tracker", unique: true
    t.index ["menu_item_projection_id"], name: "index_menu_item_tracker_mappings_on_menu_item_projection_id"
  end

  create_table "store_clients", force: :cascade do |t|
    t.string "api_key_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "last_seen_at"
    t.datetime "linked_at"
    t.string "name", null: false
    t.datetime "revoked_at"
    t.integer "store_id", null: false
    t.datetime "updated_at", null: false
    t.index ["api_key_digest"], name: "index_store_clients_on_api_key_digest", unique: true
    t.index ["linked_at"], name: "index_store_clients_on_linked_at"
    t.index ["store_id", "name"], name: "index_store_clients_on_store_and_name", unique: true
    t.index ["store_id"], name: "index_store_clients_on_store_id"
  end

  create_table "store_notification_settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "last_notified_flag_id"
    t.integer "store_id", null: false
    t.string "telegram_chat_id"
    t.boolean "telegram_enabled", default: false, null: false
    t.datetime "updated_at", null: false
    t.index ["last_notified_flag_id"], name: "index_store_notification_settings_on_last_notified_flag_id"
    t.index ["store_id"], name: "index_store_notification_settings_on_store_id", unique: true
  end

  create_table "store_users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "role", default: "owner", null: false
    t.integer "store_id", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["store_id", "user_id"], name: "index_store_users_on_store_and_user", unique: true
    t.index ["store_id"], name: "index_store_users_on_store_id"
    t.index ["store_id"], name: "index_store_users_on_store_owner_role", unique: true, where: "role = 'owner'"
    t.index ["user_id"], name: "index_store_users_on_user_id"
  end

  create_table "stores", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.integer "owner_user_id", null: false
    t.string "timezone", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_user_id"], name: "index_stores_on_owner_user_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "updated_at", null: false
    t.index "LOWER(email)", name: "index_users_on_lower_email", unique: true
  end

  add_foreign_key "anomaly_flags", "anomaly_rules"
  add_foreign_key "anomaly_flags", "event_batches"
  add_foreign_key "anomaly_flags", "ingredient_trackers"
  add_foreign_key "anomaly_flags", "stores"
  add_foreign_key "anomaly_rules", "stores"
  add_foreign_key "event_batches", "stores"
  add_foreign_key "events", "event_batches"
  add_foreign_key "events", "stores"
  add_foreign_key "ingredient_trackers", "stores"
  add_foreign_key "inventory_movements", "ingredient_trackers"
  add_foreign_key "inventory_movements", "stores"
  add_foreign_key "inventory_yield_configs", "ingredient_trackers"
  add_foreign_key "menu_item_projections", "event_batches", column: "created_from_batch_id"
  add_foreign_key "menu_item_projections", "stores"
  add_foreign_key "menu_item_tracker_mappings", "ingredient_trackers"
  add_foreign_key "menu_item_tracker_mappings", "menu_item_projections"
  add_foreign_key "store_clients", "stores"
  add_foreign_key "store_notification_settings", "stores"
  add_foreign_key "store_users", "stores"
  add_foreign_key "store_users", "users"
  add_foreign_key "stores", "users", column: "owner_user_id"
end
