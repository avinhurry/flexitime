class CreateLeaveSettings < ActiveRecord::Migration[8.1]
  def change
    create_table :leave_settings do |t|
      t.references :user, index: { unique: true }, null: false, foreign_key: true
      t.decimal :entitlement, precision: 5, scale: 2, null: false
      t.integer :start_day, null: false
      t.integer :start_month, null: false

      t.timestamps
    end
  end
end
