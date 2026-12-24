require "rails_helper"

RSpec.describe AnnualLeave::Balance do
  let(:user) { create(:user, working_days_per_week: 4, contracted_hours: 37) }
  let(:monday) { Date.new(2028, 4, 10) }
  let(:balance) { described_class.new(user, monday) }

  before do
    user.create_leave_setting!(entitlement: 25, start_day: 1, start_month: 4)
  end

  it "leaves 21 days after booking four working days" do
    user.leave_bookings.create!(starts_on: monday, ends_on: monday + 3)

    expect(balance.booked).to eq(4)
    expect(balance.remaining).to eq(21)
  end

  it "deducts five days for a full week even when working compressed hours" do
    user.leave_bookings.create!(starts_on: monday, ends_on: monday + 4)

    expect(balance.booked).to eq(5)
  end

  it "excludes weekends, Good Friday and Easter Monday" do
    BankHoliday.create!(date: monday + 4, title: "Good Friday")
    BankHoliday.create!(date: monday + 7, title: "Easter Monday")
    user.leave_bookings.create!(starts_on: monday, ends_on: monday + 8)

    expect(balance.booked).to eq(5)
  end

  it "keeps the half day in the entitlement when booking a full day" do
    user.leave_setting.update!(entitlement: 25.5)
    user.leave_bookings.create!(starts_on: monday)

    expect(balance.booked).to eq(1)
    expect(balance.remaining).to eq(24.5)
  end

  it "only deducts a shared date once if it stops being a bank holiday" do
    holiday = BankHoliday.create!(date: monday + 2, title: "Bank holiday")
    first = user.leave_bookings.create!(starts_on: monday, ends_on: monday + 2)
    second = user.leave_bookings.create!(starts_on: monday + 2, ends_on: monday + 4)
    expect(described_class.new(user, monday).booked).to eq(4)

    holiday.destroy!

    expect(balance.days_for(first)).to eq(3)
    expect(balance.days_for(second)).to eq(2)
    expect(balance.booked).to eq(5)
    expect(balance.remaining).to eq(20)
    expect(described_class.new(user, monday, excluding: first.id).booked).to eq(3)
  end

  it "splits the booking across leave years" do
    user.leave_bookings.create!(starts_on: Date.new(2027, 3, 31), ends_on: Date.new(2027, 4, 2))

    previous = described_class.new(user, Date.new(2027, 3, 31))
    expect(previous.remaining).to eq(24)
    expect(described_class.new(user, Date.new(2027, 4, 1)).remaining).to eq(23)
  end

  it "ignores manual credits and other users' leave" do
    user.day_credits.create!(credit_date: monday, credit_type: "annual_leave")
    create(:user, email: "other@example.com").leave_bookings.create!(starts_on: monday)

    expect(balance.booked).to eq(0)
  end
end
