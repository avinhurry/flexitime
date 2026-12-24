class LeaveSetting < ApplicationRecord
  belongs_to :user

  validates :entitlement, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 366 }
  validate :valid_start_date

  def year_for(date)
    year = date.year
    year -= 1 if date < Date.new(year, start_month, start_day)
    start_date = Date.new(year, start_month, start_day)
    start_date..(start_date.next_year - 1)
  end

  private

  def valid_start_date
    return if start_day&.positive? && start_month&.positive? && Date.valid_date?(2001, start_month, start_day)

    errors.add(:base, "Choose a start date that falls every year.")
  end
end
