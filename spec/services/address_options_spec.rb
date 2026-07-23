require "rails_helper"

RSpec.describe AddressOptions do
  describe ".countries" do
    it "lists countries with the Philippines first and coded" do
      countries = described_class.countries

      expect(countries).to be_present
      expect(countries.first).to eq([ "Philippines", "PH" ])
      # Every other country carries no code (only the structured PH cascades).
      expect(countries.drop(1).map(&:last).compact).to be_empty
      rest = countries.drop(1).map(&:first)
      expect(rest).to eq(rest.sort_by(&:downcase))
    end
  end

  describe ".states" do
    it "returns PH provinces (with NCR) as [name, code] pairs" do
      states = described_class.states("PH")
      names = states.map(&:first)

      expect(states).to all(match([ a_kind_of(String), a_kind_of(String) ]))
      expect(names).to include("Cebu")
      expect(names).to include("National Capital Region (NCR)")
    end

    it "returns [] for a non-structured country" do
      expect(described_class.states("US")).to eq([])
    end
  end

  describe ".cities" do
    it "returns cities/municipalities for a province code" do
      cebu_code = described_class.province_code_for("Cebu")
      cities = described_class.cities("PH", cebu_code)

      expect(cities).to be_present
      expect(cities).to all(be_a(String))
    end

    it "returns cities for NCR (a region without provinces)" do
      ncr_code = described_class.province_code_for("National Capital Region (NCR)")
      cities = described_class.cities("PH", ncr_code)

      expect(cities).to be_present
      expect(cities.join(" ")).to match(/Makati/)
    end

    it "returns [] for a non-structured country or blank code" do
      expect(described_class.cities("US", "anything")).to eq([])
      expect(described_class.cities("PH", "")).to eq([])
    end
  end

  describe "membership checks" do
    it "recognizes the structured country" do
      expect(described_class.structured_country?("Philippines")).to be(true)
      expect(described_class.structured_country?("philippines")).to be(true)
      expect(described_class.structured_country?("United States")).to be(false)
    end

    it "recognizes known countries, provinces and cities" do
      city = described_class.cities("PH", described_class.province_code_for("Cebu")).first

      expect(described_class.known_country?("Philippines")).to be(true)
      expect(described_class.known_country?("United States")).to be(true)
      expect(described_class.known_state?("Philippines", "Cebu")).to be(true)
      expect(described_class.known_city?("Philippines", "Cebu", city)).to be(true)
    end

    it "rejects values absent from the dataset" do
      expect(described_class.known_country?("Nowhereland")).to be(false)
      expect(described_class.known_state?("Philippines", "Atlantis")).to be(false)
      expect(described_class.known_state?("United States", "California")).to be(false)
      expect(described_class.known_city?("Philippines", "Cebu", "El Dorado")).to be(false)
    end
  end
end
