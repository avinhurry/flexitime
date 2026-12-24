class CreateLeaveBookings < ActiveRecord::Migration[8.1]
  def change
    create_table :leave_bookings do |t|
      t.references :user, null: false, foreign_key: true
      t.date :starts_on, null: false
      t.date :ends_on, null: false

      t.timestamps
    end

    add_index :leave_bookings, [ :user_id, :starts_on, :ends_on ]
  end
end
