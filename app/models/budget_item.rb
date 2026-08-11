# == Schema Information
#
# Table name: budget_items
#
#  id                   :bigint           not null, primary key
#  allocated_cost       :decimal(10, 2)   not null
#  notes                :text
#  position             :integer          default(0), not null
#  venue_role           :integer
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  event_id             :bigint           not null
#  supplier_category_id :bigint
#
# Indexes
#
#  index_budget_items_on_event_id                           (event_id)
#  index_budget_items_on_event_id_and_position              (event_id,position)
#  index_budget_items_on_event_id_and_supplier_category_id  (event_id,supplier_category_id) UNIQUE WHERE (supplier_category_id IS NOT NULL)
#  index_budget_items_on_event_id_and_venue_role            (event_id,venue_role) UNIQUE WHERE (venue_role IS NOT NULL)
#  index_budget_items_on_supplier_category_id               (supplier_category_id)
#
# Foreign Keys
#
#  fk_rails_...  (event_id => events.id)
#  fk_rails_...  (supplier_category_id => supplier_categories.id)
#
class BudgetItem < ApplicationRecord
  enum :venue_role, EventVenue.roles, prefix: :venue_role

  belongs_to :event
  belongs_to :supplier_category, optional: true

  scope :for_venues, -> { where.not(venue_role: nil) }
  scope :for_suppliers, -> { where.not(supplier_category_id: nil) }

  before_create :set_position_to_last

  validates :allocated_cost, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :venue_role, uniqueness: { scope: :event_id }, allow_nil: true
  validates :supplier_category_id, uniqueness: { scope: :event_id }, allow_nil: true
  validate :exactly_one_subject
  validate :supplier_category_belongs_to_event

  def name
    venue_role.present? ? "#{venue_role.humanize} venue" : supplier_category&.name
  end

  def currency
    event&.currency
  end

  private

  def set_position_to_last
    self.position = (event.budget_items.maximum(:position) || -1) + 1
  end

  def exactly_one_subject
    return if venue_role.present? ^ supplier_category_id.present?

    errors.add(:base, "Choose either a venue role or a supplier category.")
  end

  def supplier_category_belongs_to_event
    return if supplier_category.blank? || supplier_category.event_id == event_id

    errors.add(:supplier_category, "must belong to this event")
  end
end
