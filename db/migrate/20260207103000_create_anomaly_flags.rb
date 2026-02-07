class CreateAnomalyFlags < ActiveRecord::Migration[8.1]
  def change
    create_table :anomaly_flags do |t|
      t.references :store, null: false, foreign_key: true
      t.references :anomaly_rule, null: false, foreign_key: true
      t.references :event_batch, null: false, foreign_key: true
      t.string :message, null: false
      t.datetime :triggered_at, null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.timestamps
    end

    add_index :anomaly_flags, [:store_id, :anomaly_rule_id, :event_batch_id], unique: true, name: "index_flags_on_store_rule_batch"
  end
end
