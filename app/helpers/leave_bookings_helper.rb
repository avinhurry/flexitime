module LeaveBookingsHelper
  def leave_days(value)
    number_with_precision(value, precision: 2, strip_insignificant_zeros: true)
  end
end
