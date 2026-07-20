# == Schema Information
#
# Table name: addresses
#
#  id               :bigint           not null, primary key
#  addressable_type :string           not null
#  city             :string
#  country          :string
#  line1            :text
#  line2            :text
#  state            :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  addressable_id   :bigint           not null
#
# Indexes
#
#  index_addresses_on_addressable  (addressable_type,addressable_id) UNIQUE
#

class Address < ApplicationRecord
  belongs_to :addressable, polymorphic: true

  # True when no address field carries a value. Used to decide whether the
  # record is worth showing/persisting (see reject_if on the owning model).
  def blank?
    [ line1, line2, city, state, country ].all?(&:blank?)
  end

  # Present street lines, in order, for stacked display.
  def lines
    [ line1, line2 ].compact_blank
  end

  # "City, State, Country" with blanks omitted.
  def city_state_country
    [ city, state, country ].compact_blank.join(", ")
  end
end
