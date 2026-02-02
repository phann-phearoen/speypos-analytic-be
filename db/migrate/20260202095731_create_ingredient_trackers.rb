class CreateIngredientTrackers < ActiveRecord::Migration[8.1]
  def change
    create_table :ingredient_trackers do |t|
      t.references :store, null: false, foreign_key: true
      t.string :name, null: false
      t.string :base_unit, null: false

      t.timestamps
    end

    add_index :ingredient_trackers, %i[store_id name], unique: true
  end
end
