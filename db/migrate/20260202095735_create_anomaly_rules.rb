class CreateAnomalyRules < ActiveRecord::Migration[8.1]
  def change
    create_table :anomaly_rules do |t|
      t.references :store, null: false, foreign_key: true
      t.string :name, null: false
      t.boolean :enabled, null: false, default: true
      t.string :rule_type, null: false
      t.decimal :threshold_numeric, precision: 12, scale: 4
      t.decimal :threshold_percent, precision: 5, scale: 2

      t.timestamps
    end

    add_index :anomaly_rules, %i[store_id name], unique: true
  end
end
