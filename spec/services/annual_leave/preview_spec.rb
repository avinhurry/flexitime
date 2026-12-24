require "rails_helper"

RSpec.describe AnnualLeave::Preview do
  let(:user) { create(:user) }

  before do
    user.create_leave_setting!(start_day: 1, start_month: 4, entitlement: 25.5)
  end

  it "replaces the original dates when previewing an edit" do
    booking = user.leave_bookings.create!(starts_on: "2028-04-10")
    user.leave_bookings.create!(starts_on: "2028-04-11")
    booking.assign_attributes(starts_on: "2028-04-12", ends_on: "2028-04-13")

    deduction = described_class.new(booking).deductions.sole

    expect(deduction).to have_attributes(days: 2, remaining: 22.5)
    expect(booking.reload.starts_on).to eq(Date.new(2028, 4, 10))
  end

  it "shows the remaining balance for each leave year" do
    booking = user.leave_bookings.build(starts_on: "2027-03-31", ends_on: "2027-04-02")

    previous, current = described_class.new(booking).deductions

    expect(previous).to have_attributes(year_start: Date.new(2026, 4, 1), days: 1, remaining: 24.5)
    expect(current).to have_attributes(year_start: Date.new(2027, 4, 1), days: 2, remaining: 23.5)
  end

  it "skips the preview when the booking spans more than two leave years" do
    booking = user.leave_bookings.build(starts_on: "2027-03-31", ends_on: "2028-04-01")

    preview = described_class.new(booking)

    expect(preview.spans_more_than_two_years?).to be(true)
    expect(preview.deductions).to be_empty
  end
end
