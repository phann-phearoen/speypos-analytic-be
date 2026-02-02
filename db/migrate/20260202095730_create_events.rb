class CreateEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :events do |t|
      t.references :store, null: false, foreign_key: true
      t.references :event_batch, null: false, foreign_key: true
      t.string :event_type, null: false
      t.json :payload, null: false, default: {}
      t.datetime :occurred_at, null: false

      t.timestamps
    end

    add_index :events, %i[store_id occurred_at]
    add_index :events, :event_type
  end
end
