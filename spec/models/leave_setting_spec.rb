require "rails_helper"

RSpec.describe LeaveSetting, type: :model do
  let(:setting) { described_class.new(user: build(:user), start_day: 1, start_month: 4, entitlement: 25) }

  it "starts a new leave year on 1 April" do
    expect(setting.year_for(Date.new(2027, 3, 31))).to eq(Date.new(2026, 4, 1)..Date.new(2027, 3, 31))
    expect(setting.year_for(Date.new(2027, 4, 1))).to eq(Date.new(2027, 4, 1)..Date.new(2028, 3, 31))
  end

  it "requires a date that exists every year" do
    setting.assign_attributes(start_day: 29, start_month: 2)

    expect(setting).not_to be_valid
  end
end
