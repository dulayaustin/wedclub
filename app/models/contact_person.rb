# == Schema Information
#
# Table name: contact_people
#
#  id               :bigint           not null, primary key
#  contactable_type :string           not null
#  contactable_id   :bigint           not null
#  name             :string           not null
#  role             :string
#  notes            :text
#  is_primary       :boolean          default(FALSE), not null
#  position         :integer
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
# Indexes
#
#  index_contact_people_on_contactable  (contactable_type,contactable_id)
#
class ContactPerson < ApplicationRecord
  belongs_to :contactable, polymorphic: true

  has_many :contact_channels,
           -> { order(:position, :id) },
           dependent: :destroy,
           inverse_of: :contact_person

  accepts_nested_attributes_for :contact_channels,
                                allow_destroy: true,
                                reject_if:     :all_blank

  validates :name, presence: true

  before_save :unset_other_primaries, if: -> { is_primary? && is_primary_changed? }

  private

  def unset_other_primaries
    ContactPerson
      .where(contactable_type: contactable_type, contactable_id: contactable_id)
      .where.not(id: id)
      .update_all(is_primary: false)
  end
end
