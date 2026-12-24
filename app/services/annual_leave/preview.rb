module AnnualLeave
  class Preview
    Deduction = Data.define(:year_start, :days, :remaining)

    def initialize(booking)
      @booking = booking
      setting = booking.user.leave_setting
      @first_year = setting.year_for(booking.starts_on).begin
      @last_year = setting.year_for(booking.ends_on).begin
    end

    def spans_more_than_two_years?
      @last_year > @first_year.next_year
    end

    def deductions
      return [] if spans_more_than_two_years?

      [ @first_year, @last_year ].uniq.map do |date|
        balance = Balance.new(@booking.user, date, excluding: @booking.id)
        days = balance.days_for(@booking)
        Deduction.new(date, days, balance.remaining - days)
      end
    end
  end
end
