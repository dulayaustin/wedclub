# frozen_string_literal: true

# Data source for the cascading address dropdowns. The Philippines is the only
# structured country (PSGC provinces/cities); other countries use free-text.
module AddressOptions
  OTHER   = "__other__"
  PH_CODE = "PH"
  PH_NAME = "Philippines"

  REGION_NAME_OVERRIDES = { "1300000000" => "Metro Manila" }.freeze

  class << self
    def countries
      cached("countries") do
        list = ISO3166::Country.all.map { |c| [ c.common_name.presence || c.iso_short_name, (c.alpha2 == PH_CODE ? PH_CODE : nil) ] }
        ph, rest = list.partition { |_, code| code == PH_CODE }
        ph + rest.sort_by { |name, _| name.to_s.downcase }
      end
    end

    def states(country_code)
      structured_code?(country_code) ? provinces : []
    end

    def cities(country_code, state_code)
      return [] unless structured_code?(country_code) && state_code.present?

      cached("ph/cities/#{state_code}") do
        code   = state_code.to_s
        key4   = code[0, 4]
        prefix = Psgc.provinces.any? { |p| p[:code][0, 4] == key4 } ? key4 : code[0, 2]

        Psgc.cities_municipalities
            .select { |c| c[:code].to_s.start_with?(prefix) }
            .map { |c| c[:name] }
            .uniq
            .sort_by(&:downcase)
      end
    end

    def structured_country?(country_name)
      country_name.to_s.casecmp?(PH_NAME)
    end

    def known_country?(country_name)
      return false if country_name.blank?

      countries.any? { |name, _| name.casecmp?(country_name) }
    end

    def province_code_for(state_name)
      return nil if state_name.blank?

      provinces.find { |name, _| name.casecmp?(state_name) }&.last
    end

    def known_state?(country_name, state_name)
      structured_country?(country_name) && province_code_for(state_name).present?
    end

    def known_city?(country_name, state_name, city_name)
      return false if city_name.blank?

      code = province_code_for(state_name)
      return false if code.blank?

      cities(PH_CODE, code).any? { |name| name.casecmp?(city_name) }
    end

    private

    def provinces
      cached("ph/provinces") do
        province_region_prefixes = Psgc.provinces.map { |p| p[:region_code].to_s[0, 2] }.uniq
        regionless = Psgc.regions.reject { |r| province_region_prefixes.include?(r[:code][0, 2]) }

        entries = Psgc.provinces.map { |p| [ p[:name], p[:code] ] } +
                  regionless.map { |r| [ REGION_NAME_OVERRIDES.fetch(r[:code], r[:name]), r[:code] ] }
        entries.sort_by { |name, _| name.downcase }
      end
    end

    def structured_code?(country_code)
      country_code.to_s.upcase == PH_CODE
    end

    def cached(key, &block)
      Rails.cache.fetch("address_options/#{key}", expires_in: 30.days, &block)
    end
  end
end
