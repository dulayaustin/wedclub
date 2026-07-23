# frozen_string_literal: true

# Data source for the cascading address dropdowns (see
# Views::Shared::AddressSection and the address-cascade Stimulus controller).
#
# The Philippines is the only *structured* country: its Province and City dropdowns
# are driven by official PSGC data (the `Psgc` gem — regions, provinces,
# cities/municipalities, current to the PSA quarterly datafile). For every other
# country the Province and City fields fall back to free-text entry, so we only
# need the country name there.
#
# We store and display human-readable *names* in the addresses table; PSGC *codes*
# are used only to drive the cascade (a province's code fetches its cities). NCR /
# Metro Manila has no provinces, so it is surfaced as a province-level entry whose
# "cities" are the region's cities/municipalities.
#
# Results are memoized in Rails.cache since the underlying data is static.
module AddressOptions
  OTHER   = "__other__" # sentinel value for the "Other (not listed)" fallback
  PH_CODE = "PH"
  PH_NAME = "Philippines"

  class << self
    # [[name, code], ...] of all countries, Philippines first then alphabetical.
    # `code` is "PH" for the Philippines and nil otherwise — the view attaches it
    # as data-code only for the structured country so the cascade knows to fetch.
    def countries
      cached("countries") do
        list = ISO3166::Country.all.map { |c| [ c.common_name.presence || c.iso_short_name, (c.alpha2 == PH_CODE ? PH_CODE : nil) ] }
        ph, rest = list.partition { |_, code| code == PH_CODE }
        ph + rest.sort_by { |name, _| name.to_s.downcase }
      end
    end

    # [[name, code], ...] — provinces (+ regions without provinces) for a
    # structured country. Empty for any non-structured country.
    def states(country_code)
      structured_code?(country_code) ? provinces : []
    end

    # [name, ...] cities/municipalities under the given province code, for a
    # structured country. Empty otherwise.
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

    # --- View helpers (name-based) ---

    def structured_country?(country_name)
      country_name.to_s.casecmp?(PH_NAME)
    end

    def known_country?(country_name)
      return false if country_name.blank?

      countries.any? { |name, _| name.casecmp?(country_name) }
    end

    # The PSGC code for a province (or regionless region) by name, or nil.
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

    # PSGC provinces plus any region that has no provinces (currently only NCR),
    # surfaced as province-level entries. Codes are the PSGC 10-digit codes.
    def provinces
      cached("ph/provinces") do
        province_region_prefixes = Psgc.provinces.map { |p| p[:region_code].to_s[0, 2] }.uniq
        regionless = Psgc.regions.reject { |r| province_region_prefixes.include?(r[:code][0, 2]) }

        entries = Psgc.provinces.map { |p| [ p[:name], p[:code] ] } +
                  regionless.map { |r| [ r[:name], r[:code] ] }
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
