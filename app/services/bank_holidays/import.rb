require "net/http"

module BankHolidays
  class Import
    URL = URI("https://www.gov.uk/bank-holidays.json")

    def self.refresh
      return if BankHoliday.maximum(:updated_at)&.after?(1.day.ago)

      new.call
    rescue JSON::ParserError, KeyError, ArgumentError, TypeError, IOError, SystemCallError,
           Timeout::Error, SocketError, OpenSSL::SSL::SSLError, Net::ProtocolError => error
      Rails.logger.warn("Could not refresh bank holidays: #{error.message}")
    end

    def call
      feed = JSON.parse(download)
      events = feed.dig("england-and-wales", "events") if feed.is_a?(Hash)
      raise ArgumentError, "Missing bank holidays" unless events.is_a?(Array) && events.any?

      holidays = events.map do |event|
        unless event.is_a?(Hash) && event["title"].is_a?(String) && event["title"].present?
          raise ArgumentError, "Invalid bank holiday"
        end

        { date: Date.iso8601(event.fetch("date")), title: event.fetch("title") }
      end

      # A missing date could mean the feed is incomplete.
      BankHoliday.transaction do
        BankHoliday.upsert_all(holidays.uniq { |holiday| holiday[:date] }, unique_by: :date)
        BankHoliday.where(date: holidays.pluck(:date)).touch_all
      end
    end

    private

    def download
      Net::HTTP.start(URL.host, URL.port, use_ssl: true, open_timeout: 3, read_timeout: 5, max_retries: 0) do |http|
        response = http.get(URL.request_uri)
        raise IOError, "GOV.UK returned #{response.code}" unless response.is_a?(Net::HTTPSuccess)

        response.body
      end
    end
  end
end
