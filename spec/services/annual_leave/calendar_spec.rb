require "rails_helper"

RSpec.describe AnnualLeave::Calendar do
  let(:user) { create(:user) }
  let(:booking) { user.leave_bookings.build }
  let(:december) { Date.new(2025, 12, 24) }
  let(:january) { Date.new(2026, 1, 1) }

  it "loads the next month for dragging without listing its bank holidays" do
    BankHoliday.create!(date: december + 1, title: "Christmas Day")
    BankHoliday.create!(date: january, title: "New Year’s Day")
    booked = user.leave_bookings.create!(starts_on: january + 1)

    calendar = described_class.new(booking, date: december, other_date: december + 1)

    expect(calendar.months).to eq([ december.all_month ])
    expect(calendar.next_month).to eq(january.all_month)
    expect(calendar.holidays[january]).to eq("New Year’s Day")
    expect(calendar.visible_holidays).to eq({ december + 1 => "Christmas Day" })
    expect(calendar.bookings_by_date[january + 1]).to eq(booked)
  end

  it "shows both months in order when browsing into January" do
    BankHoliday.create!(date: january, title: "New Year’s Day")

    calendar = described_class.new(booking, date: january, other_date: december)

    expect(calendar.date).to eq(january)
    expect(calendar.months).to eq([ december.all_month, january.all_month ])
    expect(calendar.next_month).to be_nil
    expect(calendar.visible_holidays[january]).to eq("New Year’s Day")
  end

  it "only marks working days from the user's other bookings" do
    BankHoliday.create!(date: december + 1, title: "Christmas Day")
    BankHoliday.create!(date: december + 2, title: "Boxing Day")
    editing = user.leave_bookings.create!(starts_on: december - 1)
    booked = user.leave_bookings.create!(starts_on: december, ends_on: december + 5)
    create(:user, email: "other@example.com").leave_bookings.create!(starts_on: december - 2)

    calendar = described_class.new(editing, date: december)

    expect(calendar.bookings_by_date).to eq({ december => booked, december + 5 => booked })
  end
end
