class DropAnomalyAndYieldTables < ActiveRecord::Migration[8.1]
  def change
    drop_table :anomaly_flags, if_exists: true
    drop_table :anomaly_rules, if_exists: true
    drop_table :inventory_yield_configs, if_exists: true
  end
end
