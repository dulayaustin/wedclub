# == Schema Information
#
# Table name: supplier_categories
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  event_id   :bigint           not null
#
# Indexes
#
#  index_supplier_categories_on_event_id           (event_id)
#  index_supplier_categories_on_event_id_and_name  (event_id,name) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (event_id => events.id)
#
class SupplierCategory < ApplicationRecord
  DEFAULT_CATEGORIES = [
    "Accommodation / Prep Location",
    "Accessories",
    "Bar Service",
    "Bridal Gown",
    "Catering",
    "Coordinator",
    "Crew Meals",
    "Decoration & Styling",
    "DJ",
    "Entertainment",
    "Entourage Attire",
    "Florist",
    "Gifts",
    "Grazing Table",
    "Groom Attire",
    "Guest Shuttle",
    "Hair & Makeup",
    "Host / Emcee",
    "Invitations",
    "Live Band",
    "Officiant",
    "Planner",
    "Photo Booth",
    "Photography & Videography",
    "Rings & Jewellery",
    "Sound & Lighting",
    "Stationery",
    "Souvenirs / Favors",
    "Stylist",
    "Wedding Cake",
    "Wedding Car",
    "Other"
  ].freeze

  belongs_to :event
  has_many :event_suppliers, dependent: :nullify
  has_one :budget_item, dependent: :destroy

  validates :name, presence: true, uniqueness: { scope: :event_id }
end
