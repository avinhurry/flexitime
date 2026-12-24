require "rails_helper"

RSpec.describe "Annual leave", type: :request do
  let(:user) { create(:user) }
  let(:monday) { Date.new(2028, 4, 10) }

  it "redirects to sign in" do
    get leave_bookings_path
    expect(response).to redirect_to(sign_in_path)
  end

  it "asks for the leave settings on the first visit" do
    sign_in_as(user)
    get leave_bookings_path
    expect(response).to redirect_to(edit_leave_settings_path)
  end

  context "when signed in" do
    before do
      user.create_leave_setting!(start_day: 1, start_month: 4, entitlement: 25)
      sign_in_as(user)
      allow(BankHolidays::Import).to receive(:refresh)
    end

    it "adds, edits and deletes leave without changing the week or day credits" do
      post leave_bookings_path, params: { leave_booking: { starts_on: monday, ends_on: monday + 3 } }
      booking = user.leave_bookings.sole

      follow_redirect!
      expect(response.body).to include("1 Apr 2028 to 31 Mar 2029", "4 days this leave year")

      patch leave_booking_path(booking), params: { leave_booking: { ends_on: "" } }
      expect(booking.reload.ends_on).to eq(monday)
      follow_redirect!
      expect(response.body).to include("1 day this leave year")

      delete leave_booking_path(booking)
      expect(user.leave_bookings.reload).to be_empty
      expect(user.day_credits).to be_empty
      expect(user.week_entries).to be_empty
    end

    it "shows an error when the dates overlap" do
      user.leave_bookings.create!(starts_on: monday)

      post leave_bookings_path, params: { leave_booking: { starts_on: monday } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("You already have leave booked")
    end

    it "only allows the owner to edit or delete leave" do
      booking = create(:user, email: "other@example.com").leave_bookings.create!(starts_on: monday)

      get edit_leave_booking_path(booking)
      expect(response).to have_http_status(:not_found)
      patch leave_booking_path(booking), params: { leave_booking: { ends_on: monday + 1 } }
      expect(response).to have_http_status(:not_found)
      delete leave_booking_path(booking)
      expect(response).to have_http_status(:not_found)
    end
  end
end
