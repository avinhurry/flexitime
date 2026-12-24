class BankHoliday < ApplicationRecord
  def self.missing_years(leave_year)
    years = leave_year.begin.year..leave_year.end.year
    dates = leave_year.begin.beginning_of_year..leave_year.end.end_of_year

    years.to_a - where(date: dates).pluck(:date).map(&:year)
  end
end
