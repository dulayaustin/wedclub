# Adds a single polymorphic Address to the including model. Named HasAddress
# rather than Addressable to avoid colliding with the `addressable` gem's
# top-level Addressable module (which would shadow this concern and silently
# skip the association).
module HasAddress
  extend ActiveSupport::Concern

  included do
    has_one :address, as: :addressable, dependent: :destroy

    accepts_nested_attributes_for :address,
                                  allow_destroy: true,
                                  reject_if:     :all_blank
  end
end
