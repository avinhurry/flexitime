class CreateBankHolidays < ActiveRecord::Migration[8.1]
  def change
    create_table :bank_holidays do |t|
      t.date :date, null: false
      t.string :title, null: false

      t.timestamps
    end

    add_index :bank_holidays, :date, unique: true
  end
end
