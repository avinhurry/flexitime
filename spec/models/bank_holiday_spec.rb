require "rails_helper"

RSpec.describe BankHoliday, type: :model do
  describe ".missing_years" do
    let(:leave_year) { Date.new(2027, 4, 1)..Date.new(2028, 3, 31) }

    it "lists both years when no bank holidays have been imported" do
      expect(described_class.missing_years(leave_year)).to eq([ 2027, 2028 ])
    end

    it "checks the full calendar year even when the leave year starts in April" do
      described_class.create!(date: "2027-01-01", title: "New Year’s Day")

      expect(described_class.missing_years(leave_year)).to eq([ 2028 ])
    end

    it "returns no missing years when both years have bank holidays" do
      described_class.create!(date: "2027-03-26", title: "Good Friday")
      described_class.create!(date: "2028-04-14", title: "Good Friday")

      expect(described_class.missing_years(leave_year)).to be_empty
    end
  end
end
