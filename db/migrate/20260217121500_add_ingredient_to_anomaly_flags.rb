class AddIngredientToAnomalyFlags < ActiveRecord::Migration[8.1]
  def change
    add_reference :anomaly_flags, :ingredient_tracker, foreign_key: true

    add_index :anomaly_flags,
              [:store_id, :anomaly_rule_id, :ingredient_tracker_id],
              unique: true,
              where: "ingredient_tracker_id IS NOT NULL",
              name: "index_flags_on_store_rule_and_ingredient"
  end
end
