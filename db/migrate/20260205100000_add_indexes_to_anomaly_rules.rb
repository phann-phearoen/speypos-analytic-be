class AddIndexesToAnomalyRules < ActiveRecord::Migration[8.1]
  def change
    add_index :anomaly_rules, [:store_id, :name], unique: true, name: "index_anomaly_rules_on_store_and_name"
  end
end
