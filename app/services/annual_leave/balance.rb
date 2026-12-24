module AnnualLeave
  class Balance
    attr_reader :year, :bookings, :holidays, :entitlement, :booked

    def initialize(user, date, excluding: nil)
      setting = user.leave_setting
      @year = setting.year_for(date)
      @entitlement = setting.entitlement
      @holidays = BankHoliday.where(date: year).pluck(:date, :title).to_h
      @bookings = user.leave_bookings.during(year).where.not(id: excluding).order(:starts_on, :id).to_a

      # Two bookings can share a date that was a bank holiday when they were saved.
      counted = Set.new
      @days_by_booking = bookings.to_h do |booking|
        days = booking.working_dates(year, holidays).count { |date| counted.add?(date) }
        [ booking.id, days ]
      end
      @booked = counted.size
    end

    def days_for(booking)
      @days_by_booking.fetch(booking.id) { booking.working_dates(year, holidays).count }
    end

    def remaining
      entitlement - booked
    end
  end
end
