class LeaveBookingsController < ApplicationController
  before_action :require_settings
  before_action :set_booking, only: [ :edit, :update, :destroy ]
  before_action :refresh_bank_holidays, except: [ :destroy, :preview ]

  def index
    @booking = Current.user.leave_bookings.build
    load_dashboard(selected_date)
  end

  def edit
    load_dashboard(params[:date].present? ? selected_date : @booking.starts_on)
    render :index
  end

  def create
    @booking = Current.user.leave_bookings.build
    save_booking("Leave recorded.")
  end

  def update
    save_booking("Leave updated.")
  end

  def destroy
    @booking.destroy!
    redirect_to leave_bookings_path(date: @booking.starts_on), notice: "Leave deleted.", status: :see_other
  end

  def preview
    bookings = Current.user.leave_bookings
    @booking = params[:id].present? ? bookings.find(params[:id]) : bookings.build
    @booking.assign_attributes(booking_params)

    if @booking.valid?
      result = { message: helpers.preview_message(AnnualLeave::Preview.new(@booking)) }
      status = :ok
    else
      result = { message: @booking.errors.full_messages.to_sentence }
      status = :unprocessable_content
    end

    result[:calendar] = preview_calendar if params[:calendar] && @booking.valid_date_range?
    render json: result, status: status
  end

  private

  def preview_calendar
    @year = Current.user.leave_setting.year_for(selected_date)
    @calendar = AnnualLeave::Calendar.new(@booking, date: @booking.ends_on, other_date: @booking.starts_on)
    render_to_string(partial: "leave_bookings/calendar", formats: [ :html ])
  end

  def require_settings
    redirect_to edit_leave_settings_path unless Current.user.leave_setting
  end

  def set_booking
    @booking = Current.user.leave_bookings.find(params[:id])
  end

  def refresh_bank_holidays
    BankHolidays::Import.refresh
  end

  def selected_date
    parse_date(params[:date]) || Date.current
  end

  def parse_date(value)
    Date.iso8601(value.to_s) if value.present?
  rescue Date::Error
    nil
  end

  def load_dashboard(date)
    @date = date
    @balance = AnnualLeave::Balance.new(Current.user, date)
    @year = @balance.year
    @missing_years = BankHoliday.missing_years(@year)

    if params[:from].present?
      # Keep the first date in view while the user looks for the end date.
      @calendar = AnnualLeave::Calendar.new(@booking, date: date, other_date: parse_date(params[:from]))
    else
      @calendar = AnnualLeave::Calendar.new(@booking, date: @booking.ends_on || date, other_date: date)
    end
  end

  def save_booking(notice)
    # Check for overlaps and save under the same lock, even with two tabs open.
    saved = Current.user.with_lock { @booking.update(booking_params) }
    if saved
      redirect_to leave_bookings_path(date: @booking.starts_on), notice: notice, status: :see_other
    else
      load_dashboard(@booking.starts_on || Date.current)
      render :index, status: :unprocessable_content
    end
  end

  def booking_params
    params.require(:leave_booking).permit(:starts_on, :ends_on)
  end
end
