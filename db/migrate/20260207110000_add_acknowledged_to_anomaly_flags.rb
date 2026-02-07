class AddAcknowledgedToAnomalyFlags < ActiveRecord::Migration[8.1]
  def change
    add_column :anomaly_flags, :acknowledged, :boolean, null: false, default: false
    add_column :anomaly_flags, :acknowledged_at, :datetime
    add_index :anomaly_flags, :acknowledged
  end
end
