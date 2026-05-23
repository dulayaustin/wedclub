require 'rails_helper'

RSpec.describe CurrencyFormatting do
  let(:dummy) do
    Class.new do
      include ActionView::Helpers::NumberHelper
      include CurrencyFormatting
    end.new
  end

  describe '#format_currency' do
    it 'returns "" for nil' do
      expect(dummy.format_currency(nil, currency: 'PHP')).to eq('')
    end

    it 'returns "" for blank' do
      expect(dummy.format_currency('', currency: 'PHP')).to eq('')
    end

    it 'formats PHP with peso sign and 2 decimals' do
      expect(dummy.format_currency(1234.56, currency: 'PHP')).to eq('₱1,234.56')
    end

    it 'formats USD with dollar sign' do
      expect(dummy.format_currency(1234.56, currency: 'USD')).to eq('$1,234.56')
    end

    it 'formats JPY with no decimals' do
      expect(dummy.format_currency(1234.56, currency: 'JPY')).to eq('¥1,235')
    end

    it 'formats EUR with comma decimal separator' do
      expect(dummy.format_currency(1234.56, currency: 'EUR')).to eq('€1.234,56')
    end

    it 'falls back to PHP formatting for an unknown currency code' do
      expect(dummy.format_currency(1234.56, currency: 'XYZ')).to eq('₱1,234.56')
    end
  end

  describe '#currency_symbol_for' do
    it 'returns the symbol for a supported currency' do
      expect(dummy.currency_symbol_for('USD')).to eq('$')
    end

    it 'falls back to the default currency symbol for unknown codes' do
      expect(dummy.currency_symbol_for('XYZ')).to eq('₱')
    end
  end
end
