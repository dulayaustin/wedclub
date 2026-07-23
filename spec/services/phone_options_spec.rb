require "rails_helper"

RSpec.describe PhoneOptions do
  describe ".dial_codes" do
    it "lists the Philippines first with its +63 dial code" do
      codes = described_class.dial_codes

      expect(codes).to be_present
      expect(codes.first).to eq([ "+63 Philippines", "+63" ])
    end

    it "sorts the remaining countries by name" do
      rest = described_class.dial_codes.drop(1).map(&:first)
      names = rest.map { |label| label.sub(/\A\+\d+ /, "") }
      expect(names).to eq(names.sort_by(&:downcase))
    end

    it "formats each entry as [label, dial]" do
      expect(described_class.dial_codes).to all(match([ a_kind_of(String), match(/\A\+\d+\z/) ]))
    end
  end

  describe ".split" do
    it "splits a stored value by its dial-code prefix" do
      expect(described_class.split("+63 917 123 4567")).to eq([ "+63", "917 123 4567" ])
    end

    it "defaults to +63 with an empty number when blank" do
      expect(described_class.split(nil)).to eq([ "+63", "" ])
      expect(described_class.split("  ")).to eq([ "+63", "" ])
    end

    it "falls back to +63 and the whole value when no dial code matches" do
      expect(described_class.split("917 123 4567")).to eq([ "+63", "917 123 4567" ])
    end
  end
end
