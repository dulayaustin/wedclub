# frozen_string_literal: true

# Data source for the phone country-code selector. Dial codes come from the
# `countries` gem (ISO3166), mirroring AddressOptions. The Philippines is listed
# first and used as the default.
module PhoneOptions
  PH_CODE      = "PH"
  DEFAULT_DIAL = "+63"

  class << self
    # => [["Philippines (+63)", "+63"], ["Afghanistan (+93)", "+93"], ...]
    def dial_codes
      cached("dial_codes") do
        list = ISO3166::Country.all.filter_map do |c|
          next if c.country_code.blank?

          name = c.common_name.presence || c.iso_short_name
          [ "+#{c.country_code} #{name}", "+#{c.country_code}", c.alpha2, name ]
        end

        ph, rest = list.partition { |_, _, alpha2, _| alpha2 == PH_CODE }
        (ph + rest.sort_by { |_, _, _, name| name.to_s.downcase }).map { |label, dial, _, _| [ label, dial ] }
      end
    end

    # Splits a stored phone string into [dial, national_number] by longest dial-code
    # prefix match. Falls back to [DEFAULT_DIAL, phone] when nothing matches.
    def split(phone)
      value = phone.to_s.strip
      return [ DEFAULT_DIAL, "" ] if value.blank?

      dial = dial_codes.map(&:last).uniq.select { |d| value.start_with?(d) }.max_by(&:length)
      return [ DEFAULT_DIAL, value ] if dial.nil?

      [ dial, value.delete_prefix(dial).strip ]
    end

    private

    def cached(key, &block)
      Rails.cache.fetch("phone_options/#{key}", expires_in: 30.days, &block)
    end
  end
end
