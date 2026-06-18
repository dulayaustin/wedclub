module Contactable
  extend ActiveSupport::Concern

  included do
    has_many :contact_persons,
             -> { order(is_primary: :desc, position: :asc, id: :asc) },
             as: :contactable,
             dependent: :destroy

    accepts_nested_attributes_for :contact_persons,
                                  allow_destroy: true,
                                  reject_if:     :all_blank
  end
end
