module CurrencyFormatting
  SUPPORTED_CURRENCIES = {
    "PHP" => { symbol: "₱",  precision: 2, separator: ".", delimiter: "," },
    "USD" => { symbol: "$",  precision: 2, separator: ".", delimiter: "," },
    "EUR" => { symbol: "€",  precision: 2, separator: ",", delimiter: "." },
    "GBP" => { symbol: "£",  precision: 2, separator: ".", delimiter: "," },
    "JPY" => { symbol: "¥",  precision: 0, separator: ".", delimiter: "," },
    "AUD" => { symbol: "A$", precision: 2, separator: ".", delimiter: "," },
    "SGD" => { symbol: "S$", precision: 2, separator: ".", delimiter: "," }
  }.freeze

  DEFAULT_CURRENCY = "PHP"

  def format_currency(value, currency:)
    return "" if value.blank?
    spec = spec_for(currency)
    number_to_currency(value,
      unit:      spec[:symbol],
      precision: spec[:precision],
      separator: spec[:separator],
      delimiter: spec[:delimiter])
  end

  def currency_symbol_for(currency)
    spec_for(currency)[:symbol]
  end

  # Public spec (symbol/precision/separator/delimiter) so views can hand the
  # formatting rules to JS controllers without duplicating SUPPORTED_CURRENCIES.
  def currency_format_options(currency)
    spec_for(currency)
  end

  private

  def spec_for(currency)
    SUPPORTED_CURRENCIES.fetch(currency) { SUPPORTED_CURRENCIES.fetch(DEFAULT_CURRENCY) }
  end
end
