class LeaveBooking < ApplicationRecord
  belongs_to :user

  scope :during, ->(range) { where("starts_on <= ? AND ends_on >= ?", range.end, range.begin) }

  before_validation :set_single_day
  validates :starts_on, :ends_on, presence: true
  validate :check_dates

  def valid_date_range?
    starts_on.present? && ends_on.present? && starts_on <= ends_on
  end

  def working_dates(range, holidays)
    first = [ starts_on, range.begin ].max
    last = [ ends_on, range.end ].min
    (first..last).lazy.reject { |date| date.on_weekend? || holidays.include?(date) }
  end

  private

  def set_single_day
    self.ends_on = starts_on if ends_on_before_type_cast.blank?
  end

  def check_dates
    return if errors.any?
    unless valid_date_range?
      errors.add(:ends_on, "must be on or after the start date")
      return
    end

    range = starts_on..ends_on
    holidays = BankHoliday.where(date: range).pluck(:date).to_set
    dates = working_dates(range, holidays)
    unless dates.any?
      errors.add(:base, "Choose at least one working day.")
      return
    end

    user.leave_bookings.during(range).where.not(id: id).each do |booking|
      overlap = booking.working_dates(range, holidays).first
      if overlap
        errors.add(:base, "You already have leave booked on #{overlap.strftime("%-d %b %Y")}.")
        break
      end
    end
  end
end
