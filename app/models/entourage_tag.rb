# == Schema Information
#
# Table name: entourage_tags
#
#  id         :bigint           not null, primary key
#  color      :string
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  event_id   :bigint           not null
#
# Indexes
#
#  index_entourage_tags_on_event_id           (event_id)
#  index_entourage_tags_on_event_id_and_name  (event_id,name) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (event_id => events.id)
#
class EntourageTag < ApplicationRecord
  DEFAULT_TAGS = [
    "Primary Sponsor", "Secondary Sponsor", "Mother", "Father", "Ninong", "Ninang",
    "Best Man", "Groomsmen", "Maid of Honor", "Bridesmaid", "Flower Girl", "Ring Bearer",
    "Coin Bearer", "Bible Bearer", "Junior Groomsmen", "Junior Bridesmaid", "Veil", "Cord", "Candle"
  ].freeze

  STANDARD_COLORS = [
    ThemeColor.new(name: "Black", hex: "#000000"),
    ThemeColor.new(name: "White", hex: "#FFFFFF")
  ].freeze

  def self.color_options_for(event)
    palette = event.theme_color_list
    standard_options = STANDARD_COLORS.map do |standard_color|
      palette.find { |palette_color| palette_color.hex == standard_color.hex } || standard_color
    end
    standard_options + (palette - standard_options)
  end

  belongs_to :event
  has_many :guest_entourage_tags, dependent: :destroy
  has_many :guests, through: :guest_entourage_tags

  normalizes :color, with: ->(color) { color.strip.upcase.presence }

  validates :name, presence: true, uniqueness: { scope: :event_id }
  validates :color, format: { with: ThemeColor::HEX_FORMAT }, allow_nil: true
  validate :color_must_be_selectable, if: -> { event.present? && color.present? && will_save_change_to_color? }

  def theme_color
    ThemeColor.new(name: color, hex: color) if color.present?
  end

  private

  def color_must_be_selectable
    errors.add(:color, "must be black, white or one of the event's theme colors") unless self.class.color_options_for(event).any? { |option| option.hex == color }
  end
end
