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
end
