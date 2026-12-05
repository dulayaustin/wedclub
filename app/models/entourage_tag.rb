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
    "Coin Bearer", "Bible Bearer", "Junior Groomsmen", "Junior Bridesmaid"
  ].freeze

  belongs_to :event
  has_many :guest_entourage_tags, dependent: :destroy
  has_many :guests, through: :guest_entourage_tags

  normalizes :color, with: ->(color) { color.strip.upcase.presence }

  validates :name, presence: true, uniqueness: { scope: :event_id }
  validates :color, format: { with: ThemeColor::HEX_FORMAT }, allow_nil: true
  validate :color_must_be_in_event_palette, if: -> { event.present? && color.present? && will_save_change_to_color? }

  def theme_color
    ThemeColor.new(name: color, hex: color) if color.present?
  end

  private

  def color_must_be_in_event_palette
    errors.add(:color, "must be one of the event's theme colors") unless event.theme_color_list.any? { |palette_color| palette_color.hex == color }
  end
end
