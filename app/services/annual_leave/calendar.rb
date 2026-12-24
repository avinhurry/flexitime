module AnnualLeave
  class Calendar
    attr_reader :date, :months, :next_month, :holidays, :bookings_by_date

    def initialize(booking, date:, other_date: nil)
      @date = date
      @months = [ date, other_date ].compact.map(&:all_month).uniq.sort_by(&:begin)
      # Have the next month ready before a drag starts.
      @next_month = date.next_month.all_month if months.one?
      ranges = next_month ? [ months.first.begin..next_month.end ] : months

      @holidays = BankHoliday.where(date: ranges).order(:date).pluck(:date, :title).to_h
      @bookings_by_date = {}
      other_bookings = booking.user.leave_bookings.where.not(id: booking.id).order(:starts_on, :id)
      ranges.each do |range|
        add_bookings(other_bookings.during(range), range)
      end
    end

    def visible_holidays
      return holidays unless next_month

      holidays.reject { |date, _| next_month.cover?(date) }
    end

    private

    def add_bookings(bookings, range)
      bookings.each do |booking|
        booking.working_dates(range, holidays).each do |day|
          @bookings_by_date[day] ||= booking
        end
      end
    end
  end
end
