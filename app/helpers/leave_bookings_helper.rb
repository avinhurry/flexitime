module LeaveBookingsHelper
  def leave_days(value)
    number_with_precision(value, precision: 2, strip_insignificant_zeros: true)
  end

  def balance_colour(label, value)
    return "text-slate-900" unless label == "Remaining"

    value.negative? ? "text-rose-700" : "summary-positive"
  end

  def booking_dates(booking)
    return format_date(booking.starts_on) if booking.starts_on == booking.ends_on

    "#{format_date(booking.starts_on)} to #{format_date(booking.ends_on)}"
  end
end
