class LeaveSettingsController < ApplicationController
  before_action :set_leave_setting

  def edit
  end

  def update
    if @leave_setting.update(leave_setting_params)
      redirect_to leave_bookings_path, notice: "Leave settings updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_leave_setting
    @leave_setting = Current.user.leave_setting || Current.user.build_leave_setting
  end

  def leave_setting_params
    params.require(:leave_setting).permit(:entitlement, :start_day, :start_month)
  end
end
