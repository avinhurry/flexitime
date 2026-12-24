require "rails_helper"

RSpec.feature "Annual leave", type: :system do
  let(:user) { create(:user) }

  before do
    allow(BankHolidays::Import).to receive(:refresh)
  end

  scenario "sets up a leave year and books a day off" do
    given_i_am_signed_in_as(user)
    when_i_set_up_my_leave_year
    and_i_book_a_day_off_manually

    then_i_see_one_day_booked_and_the_remaining_balance
  end

  scenario "returns to the same month after opening settings from annual leave" do
    given_i_am_signed_in_as(user)
    and_i_have_an_entitlement_of(25)
    when_i_open_settings_from_annual_leave
    and_i_go_back

    then_i_see_the_same_month
  end

  scenario "returns to my account after opening leave settings from there" do
    given_i_am_signed_in_as(user)
    and_i_have_an_entitlement_of(25)
    when_i_open_leave_settings_from_my_account
    and_i_go_back

    then_i_see_my_account
  end

  scenario "adjusts the entitlement by half a day and changes the start month", :js do
    given_i_am_signed_in_as(user)
    and_i_have_an_entitlement_of(25)
    when_i_add_half_a_day
    then_my_entitlement_is(25.5)
    when_i_subtract_half_a_day
    then_my_entitlement_is(25)

    when_i_change_the_start_month_to_january
    then_my_leave_year_starts_in_january
  end

  scenario "selects a range on the calendar and previews the balance", :js do
    given_i_am_signed_in_as(user)
    and_i_have_an_entitlement_of(25)
    when_i_select_leave_from("2028-04-10", to: "2028-04-13")
    then_i_see_the_preview(days: 4, remaining: 21)

    when_i_save_my_leave
    then_i_see_days_booked(4)
  end

  scenario "keeps the selected dates when the last day is already booked", :js do
    given_i_am_signed_in_as(user)
    and_i_have_an_entitlement_of(25)
    and_i_have_leave_booked_on("2028-04-13")
    when_i_select_leave_from("2028-04-10", to: "2028-04-13")

    then_i_see_the_booking_conflict
    and_the_dates_are_still_selected
    and_i_cannot_save_my_leave
  end

  scenario "drags from December into January without releasing the mouse", :js do
    given_i_am_signed_in_as(user)
    and_i_have_an_entitlement_of(25)
    and_the_bank_holidays_have_been_imported
    when_i_drag_from_december_into_january
    then_i_see_the_selection_across_both_months
    and_the_date_is_excluded("2026-01-01")
    then_i_see_the_preview(days: 5, remaining: 20)

    when_i_save_my_leave
    then_i_see_days_booked(5)
  end

  scenario "selects leave across two months and clears the dates", :js do
    given_i_am_signed_in_as(user)
    and_i_have_an_entitlement_of(25)
    when_i_select_leave_across_two_months
    then_i_see_the_selection_across_both_months
    and_the_date_is_excluded("2025-12-27")

    when_i_clear_the_dates
    then_i_see_one_month_with_no_dates_selected
  end

  def given_i_am_signed_in_as(user)
    sign_in_as(user)
  end

  def when_i_set_up_my_leave_year
    visit leave_bookings_path
    fill_in "Annual entitlement in days", with: "25.5"
    select "1", from: "leave_setting_start_day"
    select "April", from: "leave_setting_start_month"
    click_button "Save settings"
  end

  def and_i_book_a_day_off_manually
    fill_in "Start date", with: Date.new(2028, 4, 10)
    expect(page).not_to have_select("First day")
    expect(page).not_to have_select("Last day")
    click_button "Save leave"
  end

  def then_i_see_one_day_booked_and_the_remaining_balance
    expect(page).to have_text("1 day this leave year")
    expect(page).to have_text("24.5")
  end

  def and_i_have_an_entitlement_of(days)
    user.create_leave_setting!(start_day: 1, start_month: 4, entitlement: days)
  end

  def when_i_open_settings_from_annual_leave
    visit leave_bookings_path(date: "2028-04-10")
    click_link "Settings"
  end

  def when_i_open_leave_settings_from_my_account
    visit account_path
    click_link "Leave settings"
  end

  def and_i_go_back
    click_link "Back"
  end

  def then_i_see_the_same_month
    expect(page).to have_current_path(leave_bookings_path(date: "2028-04-10"))
    expect(page).to have_css("h2", text: "April 2028")
  end

  def then_i_see_my_account
    expect(page).to have_current_path(account_path)
  end

  def when_i_add_half_a_day
    visit edit_leave_settings_path
    click_button "Add half a day"
  end

  def then_my_entitlement_is(days)
    expect(page).to have_field("Annual entitlement in days", with: days.to_s)
  end

  def when_i_subtract_half_a_day
    click_button "Subtract half a day"
  end

  def when_i_change_the_start_month_to_january
    select "January", from: "leave_setting_start_month"
    click_button "Save settings"
  end

  def then_my_leave_year_starts_in_january
    expect(page).to have_text("Leave settings updated.")
    expect(user.reload.leave_setting.start_month).to eq(1)
  end

  def when_i_select_leave_from(start_date, to:)
    visit leave_bookings_path(date: start_date)
    find("button[data-date='#{start_date}']").click
    find("button[data-date='#{to}']").click
  end

  def then_i_see_the_preview(days:, remaining:)
    expect(page).to have_text("#{days} days · #{remaining} remaining after saving")
  end

  def when_i_save_my_leave
    click_button "Save leave"
  end

  def then_i_see_days_booked(days)
    expect(page).to have_text("#{days} days this leave year")
  end

  def and_i_have_leave_booked_on(date)
    user.leave_bookings.create!(starts_on: date)
  end

  def then_i_see_the_booking_conflict
    expect(page).to have_text("You already have leave booked on 13 Apr 2028.")
  end

  def and_the_dates_are_still_selected
    expect(page).to have_text("10 Apr 2028 to 13 Apr 2028")
  end

  def and_i_cannot_save_my_leave
    expect(page).to have_button("Save leave", disabled: true)
  end

  def and_the_bank_holidays_have_been_imported
    BankHoliday.create!(date: "2025-12-25", title: "Christmas Day")
    BankHoliday.create!(date: "2025-12-26", title: "Boxing Day")
    BankHoliday.create!(date: "2026-01-01", title: "New Year’s Day")
  end

  def when_i_drag_from_december_into_january
    visit leave_bookings_path(date: "2025-12-24")
    expect(page).not_to have_css("h2", text: "January 2026")

    start_day = find("button[data-date='2025-12-24']")
    mouse = page.driver.browser.action
    mouse.move_to(start_day.native).click_and_hold.move_by(12, 0).perform

    end_day = find("button[data-date='2026-01-02']")
    mouse.move_to(end_day.native).release.perform
  end

  def when_i_select_leave_across_two_months
    visit leave_bookings_path(date: "2025-12-24")
    find("button[data-date='2025-12-24']").click
    find("a[aria-label='Next month']").click
    find("button[data-date='2026-01-02']").click
  end

  def then_i_see_the_selection_across_both_months
    expect(page).to have_css("button[data-date='2025-12-24'][data-edge='first']")
    expect(page).to have_css("button[data-date='2026-01-02'][data-edge='last']")
  end

  def and_the_date_is_excluded(date)
    expect(page).to have_css("button[data-date='#{date}'][aria-pressed='false']")
  end

  def when_i_clear_the_dates
    click_link "Clear"
  end

  def then_i_see_one_month_with_no_dates_selected
    expect(page).to have_css("[data-month]", count: 1)
    expect(page).not_to have_css("button[aria-pressed='true']")
  end
end
