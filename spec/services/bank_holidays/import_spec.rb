require "rails_helper"

RSpec.describe BankHolidays::Import do
  let(:import) { described_class.new }
  let(:good_friday) { Date.new(2027, 3, 26) }

  before do
    allow(described_class).to receive(:new).and_return(import)
  end

  it "only imports England and Wales and reuses the dates for a day" do
    feed = {
      "england-and-wales" => { events: [ { date: "2027-03-26", title: "Good Friday" } ] },
      "scotland" => { events: [ { date: "2027-11-30", title: "St Andrew’s Day" } ] }
    }
    expect(import).to receive(:download).once.and_return(feed.to_json)

    2.times { described_class.refresh }

    expect(BankHoliday.pluck(:date, :title)).to eq([ [ good_friday, "Good Friday" ] ])
  end

  it "keeps the dates we already have if GOV.UK is unavailable" do
    BankHoliday.create!(date: good_friday, title: "Good Friday", updated_at: 2.days.ago)
    expect(import).to receive(:download).and_raise(Net::ReadTimeout)

    expect { described_class.refresh }.not_to change(BankHoliday, :count)
  end

  it "keeps dates missing from a partial year and updates the ones returned" do
    BankHoliday.create!(date: good_friday, title: "Good Friday", updated_at: 2.days.ago)
    BankHoliday.create!(date: good_friday + 3, title: "Easter", updated_at: 2.days.ago)
    events = [
      { date: "2027-03-29", title: "Easter Monday" },
      { date: "2027-05-03", title: "Early May bank holiday" }
    ]
    feed = { "england-and-wales" => { events: events } }
    allow(import).to receive(:download).and_return(feed.to_json)

    described_class.refresh

    expect(BankHoliday.order(:date).pluck(:title)).to eq([ "Good Friday", "Easter Monday", "Early May bank holiday" ])
  end

  it "leaves the saved dates alone if an event is invalid" do
    holiday = BankHoliday.create!(date: good_friday, title: "Good Friday", updated_at: 2.days.ago)
    events = [
      { date: "2027-03-26", title: "Updated title" },
      { date: "invalid", title: "Easter Monday" }
    ]
    feed = { "england-and-wales" => { events: events } }
    allow(import).to receive(:download).and_return(feed.to_json)

    expect { described_class.refresh }.not_to change { holiday.reload.attributes }
  end
end
