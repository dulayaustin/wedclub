# frozen_string_literal: true

ThemeColor = Data.define(:name, :hex)

class ThemeColor
  HEX_FORMAT = /\A#\h{6}\z/
  NAME_MAXIMUM_LENGTH = 40
  MAXIMUM_PER_EVENT = 12
  UNKNOWN_SWATCH_HEX = "#E5E7EB"
  DARK_TEXT_HEX = "#111111"
  LIGHT_TEXT_HEX = "#FFFFFF"
  DARK_TEXT_LUMINANCE_THRESHOLD = 0.179

  PRESETS = [
    [ "Ivory", "#FFFFF0" ],
    [ "Champagne", "#F7E7CE" ],
    [ "Butter Yellow", "#FAE8A4" ],
    [ "Mustard", "#E1AD01" ],
    [ "Gold", "#D4AF37" ],
    [ "Peach", "#FFCBA4" ],
    [ "Terracotta", "#E2725B" ],
    [ "Blush Pink", "#F4C2C2" ],
    [ "Dusty Rose", "#DCAE96" ],
    [ "Mauve", "#B784A7" ],
    [ "Burgundy", "#800020" ],
    [ "Lilac", "#C8A2C8" ],
    [ "Lavender", "#C3B1E1" ],
    [ "Powder Blue", "#B0E0E6" ],
    [ "Dusty Blue", "#8BA6C1" ],
    [ "Navy Blue", "#1F2A44" ],
    [ "Sage Green", "#9CAF88" ],
    [ "Eucalyptus", "#5F8575" ],
    [ "Olive Green", "#708238" ],
    [ "Emerald", "#046307" ],
    [ "Taupe", "#A39382" ],
    [ "Charcoal", "#36454F" ],
    [ "Classic White", "#FFFFFF" ],
    [ "Classic Black", "#111111" ]
  ].map { |name, hex| new(name: name, hex: hex) }.freeze

  def self.from_attributes(attributes)
    attributes = attributes.to_h.stringify_keys
    new(name: attributes["name"].to_s.squish, hex: attributes["hex"].to_s.strip.upcase)
  end

  def valid?
    name.present? && name.length <= NAME_MAXIMUM_LENGTH && hex.match?(HEX_FORMAT)
  end

  def swatch_hex = hex.match?(HEX_FORMAT) ? hex : UNKNOWN_SWATCH_HEX

  def text_hex = relative_luminance > DARK_TEXT_LUMINANCE_THRESHOLD ? DARK_TEXT_HEX : LIGHT_TEXT_HEX

  def to_h = { "name" => name, "hex" => hex }

  private

  def relative_luminance
    red, green, blue = swatch_hex.delete_prefix("#").scan(/\h{2}/).map { |channel| linear_channel(channel.to_i(16) / 255.0) }
    (0.2126 * red) + (0.7152 * green) + (0.0722 * blue)
  end

  def linear_channel(value)
    value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055)**2.4
  end
end
