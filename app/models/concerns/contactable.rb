module Contactable
  extend ActiveSupport::Concern

  included do
    has_many :contact_persons,
             -> { order(is_primary: :desc, position: :asc, id: :asc) },
             as: :contactable,
             dependent: :destroy
  end
end
