require "rails_helper"

RSpec.describe LeaveBooking, type: :model do
  let(:user) { create(:user) }
  let(:monday) { Date.new(2028, 4, 10) }

  it "books a single day without an end date" do
    booking = user.leave_bookings.create!(starts_on: monday)

    expect(booking.ends_on).to eq(monday)
  end

  it "rejects an end date before the start date" do
    expect(user.leave_bookings.build(starts_on: monday, ends_on: monday - 1)).not_to be_valid
  end

  it "does not book a weekend and bank holidays on their own" do
    BankHoliday.create!(date: monday + 4, title: "Good Friday")
    BankHoliday.create!(date: monday + 7, title: "Easter Monday")

    expect(user.leave_bookings.build(starts_on: monday + 4, ends_on: monday + 7)).not_to be_valid
  end

  it "does not allow the same day to be booked twice" do
    user.leave_bookings.create!(starts_on: monday)

    expect(user.leave_bookings.build(starts_on: monday)).not_to be_valid
  end

  it "allows bookings that only overlap on a bank holiday" do
    BankHoliday.create!(date: monday + 4, title: "Good Friday")
    user.leave_bookings.create!(starts_on: monday, ends_on: monday + 4)

    expect(user.leave_bookings.build(starts_on: monday + 4, ends_on: monday + 8)).to be_valid
  end

  it "allows an edit but not another booking covering the same day" do
    booking = user.leave_bookings.create!(starts_on: monday, ends_on: monday + 1)
    booking.update!(ends_on: monday + 2)

    other = user.leave_bookings.build(starts_on: monday + 2, ends_on: monday + 3)
    expect(other).not_to be_valid
    expect(other.errors[:base]).to include("You already have leave booked on 12 Apr 2028.")
  end

  it "allows another user to book the same dates" do
    user.leave_bookings.create!(starts_on: monday)
    other = create(:user, email: "other@example.com")

    expect(other.leave_bookings.build(starts_on: monday)).to be_valid
  end
end
