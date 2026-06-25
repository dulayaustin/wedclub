require 'rails_helper'

RSpec.describe Address, type: :model do
  describe 'associations' do
    it { should belong_to(:addressable) }
  end

  describe '#blank?' do
    it 'is true when every field is blank' do
      expect(described_class.new.blank?).to be true
    end

    it 'is false when any field is present' do
      expect(described_class.new(city: "Cebu").blank?).to be false
    end
  end

  describe '#lines' do
    it 'returns only the present street lines, in order' do
      address = described_class.new(line1: "1 Ayala Ave", line2: "")
      expect(address.lines).to eq([ "1 Ayala Ave" ])
    end
  end

  describe '#city_state_country' do
    it 'joins the present parts with commas' do
      address = described_class.new(city: "Cebu", state: nil, country: "Philippines")
      expect(address.city_state_country).to eq("Cebu, Philippines")
    end
  end
end
