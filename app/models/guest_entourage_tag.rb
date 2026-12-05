# == Schema Information
#
# Table name: guest_entourage_tags
#
#  id               :bigint           not null, primary key
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  entourage_tag_id :bigint           not null
#  guest_id         :bigint           not null
#
# Indexes
#
#  index_guest_entourage_tags_on_entourage_tag_id               (entourage_tag_id)
#  index_guest_entourage_tags_on_guest_id                       (guest_id)
#  index_guest_entourage_tags_on_guest_id_and_entourage_tag_id  (guest_id,entourage_tag_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (entourage_tag_id => entourage_tags.id)
#  fk_rails_...  (guest_id => guests.id)
#
class GuestEntourageTag < ApplicationRecord
  belongs_to :guest
  belongs_to :entourage_tag

  validates :entourage_tag_id, uniqueness: { scope: :guest_id }
end
