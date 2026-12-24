require "rails_helper"

RSpec.describe "Leave settings", type: :request do
  let(:user) { create(:user) }

  it "redirects to sign in" do
    get edit_leave_settings_path
    expect(response).to redirect_to(sign_in_path)
  end

  it "saves the leave year and updates the entitlement" do
    sign_in_as(user)
    patch leave_settings_path, params: { leave_setting: { entitlement: 25, start_day: 1, start_month: 4 } }
    patch leave_settings_path, params: { leave_setting: { entitlement: 25.5 } }

    expect(user.reload.leave_setting).to have_attributes(entitlement: 25.5, start_day: 1, start_month: 4)
  end

  it "keeps the link back to the calendar when the start date is invalid" do
    user.create_leave_setting!(start_day: 1, start_month: 4, entitlement: 25)
    sign_in_as(user)
    date = "2028-04-10"

    patch leave_settings_path(date: date), params: { leave_setting: { start_day: 31, start_month: 4 } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(Capybara.string(response.body)).to have_link("Back", href: leave_bookings_path(date: date))
  end
end
