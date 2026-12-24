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

    it "shows weekends, bank holidays and booked leave on the calendar" do
      BankHoliday.create!(date: monday + 4, title: "Good Friday")
      booking = user.leave_bookings.create!(starts_on: monday)

      get leave_bookings_path(date: monday)

      calendar = Capybara.string(response.body)
      expect(calendar).to have_css("button[aria-label='10 Apr 2028, Booked'][data-edit='#{edit_leave_booking_path(booking)}']")
      expect(calendar).to have_css("button[aria-label='14 Apr 2028, Good Friday']")
      expect(calendar).to have_css("button[aria-label='15 Apr 2028, Weekend']")
    end

    it "previews a single day when the end date is blank" do
      post preview_leave_bookings_path, params: {
        leave_booking: { starts_on: monday, ends_on: "" }, calendar: "1"
      }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["message"]).to eq("1 day · 24 remaining after saving")
      expect(response.parsed_body["calendar"]).to include("April 2028")
    end

    it "leaves out the calendar when the end date is before the start date" do
      post preview_leave_bookings_path, params: {
        leave_booking: { starts_on: monday, ends_on: monday - 1 }, calendar: "1"
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body).not_to have_key("calendar")
    end

    it "shows the calendar and the overlap when the last day is already booked" do
      user.leave_bookings.create!(starts_on: monday + 3)

      post preview_leave_bookings_path, params: {
        leave_booking: { starts_on: monday, ends_on: monday + 3 }, calendar: "1"
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["message"]).to eq("You already have leave booked on 13 Apr 2028.")
      expect(response.parsed_body["calendar"]).to include("13 Apr 2028, Booked")
      expect(user.leave_bookings.count).to eq(1)
    end

    it "previews an edit without counting the original booking twice" do
      booking = user.leave_bookings.create!(starts_on: monday)

      post preview_leave_bookings_path(id: booking.id), params: {
        leave_booking: { starts_on: monday, ends_on: monday + 3 }
      }

      expect(response.parsed_body["message"]).to include("4 days · 21 remaining")
      expect(booking.reload.ends_on).to eq(monday)
    end

    context "when booking leave over Christmas" do
      let(:dates) { { starts_on: "2025-12-24", ends_on: "2026-01-02" } }

      before do
        BankHoliday.create!(date: "2025-12-25", title: "Christmas Day")
        BankHoliday.create!(date: "2025-12-26", title: "Boxing Day")
        BankHoliday.create!(date: "2026-01-01", title: "New Year’s Day")
      end

      it "shows both months and deducts five days" do
        post preview_leave_bookings_path, params: { leave_booking: dates, calendar: "1" }

        expect(response.parsed_body["message"]).to include("5 days · 20 remaining")
        calendar = Capybara.string(response.parsed_body["calendar"])
        expect(calendar.all("h2").map(&:text)).to eq([ "December 2025", "January 2026" ])
        expect(calendar).to have_text("25 Dec Christmas Day")
        expect(calendar).to have_text("1 Jan New Year’s Day")
        expect(calendar).to have_text("Weekend", count: 1)
      end

      it "shows both months when editing and leaves out the booking being edited" do
        booking = user.leave_bookings.create!(dates)
        user.leave_bookings.create!(starts_on: "2026-01-05")

        get edit_leave_booking_path(booking)

        calendar = Capybara.string(response.body)
        expect(calendar).to have_css("button[aria-label='24 Dec 2025']")
        expect(calendar).to have_css("button[aria-label='2 Jan 2026']")
        expect(calendar).to have_css("button[aria-label='5 Jan 2026, Booked']")
      end

      it "keeps December in view while choosing the end date in January" do
        get leave_bookings_path(date: "2026-01-01", from: "2025-12-24")

        calendar = Capybara.string(response.body)
        expect(calendar).to have_css("h2", text: "December 2025")
        expect(calendar).to have_css("h2", text: "January 2026")
      end

      it "returns to one month when the dates are in December" do
        post preview_leave_bookings_path, params: { leave_booking: dates.merge(ends_on: "2025-12-31"), calendar: "1" }

        calendar = Capybara.string(response.parsed_body["calendar"])
        expect(calendar.all("[data-leave-calendar-target='month'] h2").map(&:text)).to eq([ "December 2025" ])
        expect(calendar).to have_css("section[hidden] button[aria-label='1 Jan 2026, New Year’s Day']", visible: :all)
        expect(calendar).not_to have_text("1 Jan New Year’s Day")
      end
    end

    it "shows the deduction for each leave year before saving" do
      post preview_leave_bookings_path, params: {
        leave_booking: { starts_on: "2027-03-31", ends_on: "2027-04-02" }
      }

      expect(response.parsed_body["message"]).to eq(
        "1 Apr 2026 onwards · 1 day · 24 remaining after saving\n" \
        "1 Apr 2027 onwards · 2 days · 23 remaining after saving"
      )
      expect(user.leave_bookings).to be_empty
    end

    it "asks the user to check each balance for bookings spanning more than two leave years" do
      post preview_leave_bookings_path, params: {
        leave_booking: { starts_on: "2027-03-31", ends_on: "2028-04-01" }
      }

      expect(response.parsed_body["message"]).to eq(
        "This booking spans more than two leave years. Check each balance after saving."
      )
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
