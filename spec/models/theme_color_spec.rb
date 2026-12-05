require "rails_helper"

RSpec.describe ThemeColor do
  describe "#text_hex" do
    it "uses dark text on light colors" do
      expect(described_class.new(name: "Ivory", hex: "#FFFFF0").text_hex).to eq(ThemeColor::DARK_TEXT_HEX)
      expect(described_class.new(name: "Sage Green", hex: "#9CAF88").text_hex).to eq(ThemeColor::DARK_TEXT_HEX)
    end

    it "uses light text on dark colors" do
      expect(described_class.new(name: "Navy Blue", hex: "#1F2A44").text_hex).to eq(ThemeColor::LIGHT_TEXT_HEX)
      expect(described_class.new(name: "Burgundy", hex: "#800020").text_hex).to eq(ThemeColor::LIGHT_TEXT_HEX)
    end
  end
end
