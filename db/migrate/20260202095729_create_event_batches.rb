class CreateEventBatches < ActiveRecord::Migration[8.1]
  def change
    create_table :event_batches do |t|
      t.references :store, null: false, foreign_key: true
      t.date :business_date, null: false
      t.string :source, null: false

      t.timestamps
    end

    add_index :event_batches, %i[store_id business_date]
  end
end
