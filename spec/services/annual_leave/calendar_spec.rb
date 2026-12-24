require "rails_helper"

RSpec.describe AnnualLeave::Calendar do
  let(:user) { create(:user) }
  let(:booking) { user.leave_bookings.build }
  let(:christmas_eve) { Date.new(2025, 12, 24) }
  let(:christmas_day) { Date.new(2025, 12, 25) }
  let(:new_years_day) { Date.new(2026, 1, 1) }

  it "loads the next month for dragging without listing its bank holidays" do
    BankHoliday.create!(date: christmas_day, title: "Christmas Day")
    BankHoliday.create!(date: new_years_day, title: "New Year’s Day")
    booked = user.leave_bookings.create!(starts_on: "2026-01-02")

    calendar = described_class.new(booking, date: christmas_eve, other_date: christmas_day)

    expect(calendar.months).to eq([ christmas_eve.all_month ])
    expect(calendar.next_month).to eq(new_years_day.all_month)
    expect(calendar.holidays[new_years_day]).to eq("New Year’s Day")
    expect(calendar.visible_holidays).to eq({ christmas_day => "Christmas Day" })
    expect(calendar.bookings_by_date[booked.starts_on]).to eq(booked)
  end

  it "shows both months in order when browsing into January" do
    BankHoliday.create!(date: new_years_day, title: "New Year’s Day")

    calendar = described_class.new(booking, date: new_years_day, other_date: christmas_eve)

    expect(calendar.date).to eq(new_years_day)
    expect(calendar.months).to eq([ christmas_eve.all_month, new_years_day.all_month ])
    expect(calendar.next_month).to be_nil
    expect(calendar.visible_holidays[new_years_day]).to eq("New Year’s Day")
  end

  it "only marks working days from the user's other bookings" do
    monday = Date.new(2025, 12, 29)
    BankHoliday.create!(date: christmas_day, title: "Christmas Day")
    BankHoliday.create!(date: "2025-12-26", title: "Boxing Day")
    editing = user.leave_bookings.create!(starts_on: "2025-12-23")
    booked = user.leave_bookings.create!(starts_on: christmas_eve, ends_on: monday)
    create(:user, email: "other@example.com").leave_bookings.create!(starts_on: "2025-12-22")

    calendar = described_class.new(editing, date: christmas_eve)

    expect(calendar.bookings_by_date).to eq({ christmas_eve => booked, monday => booked })
  end
end
