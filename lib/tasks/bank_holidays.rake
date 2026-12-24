namespace :bank_holidays do
  desc "Refresh bank holidays for England and Wales"
  task import: :environment do
    BankHolidays::Import.new.call
  end
end
