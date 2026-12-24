module LeaveBookingsHelper
  def month_path(date)
    @booking.persisted? ? edit_leave_booking_path(@booking, date: date) : leave_bookings_path(date: date)
  end

  def calendar_day_label(date, holiday, booking)
    label = [ format_date(date), holiday ]
    label << "Weekend" if date.on_weekend?
    label << "Booked" if booking
    label << "Start of leave year" if date == @year.begin
    label.compact.join(", ")
  end

  def calendar_day_colour(date, holiday, booking)
    return "bg-teal-100 text-teal-900" if holiday
    return "bg-slate-100 text-slate-500" if date.on_weekend?
    return "bg-brand" if booking

    @year.cover?(date) ? "text-slate-900" : "text-slate-400"
  end

  def leave_days(value)
    number_with_precision(value, precision: 2, strip_insignificant_zeros: true)
  end

  def preview_message(preview)
    if preview.spans_more_than_two_years?
      return "This booking spans more than two leave years. Check each balance after saving."
    end

    deductions = preview.deductions
    deductions.map do |deduction|
      prefix = "#{format_date(deduction.year_start)} onwards · " if deductions.many?
      days = pluralize(leave_days(deduction.days), "day")
      "#{prefix}#{days} · #{leave_days(deduction.remaining)} remaining after saving"
    end.join("\n")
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
