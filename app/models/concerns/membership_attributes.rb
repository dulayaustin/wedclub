module MembershipAttributes
  extend ActiveSupport::Concern

  included do
    enum :role, { coordinator: 0, bride: 1, groom: 2 }
    enum :access_level, { full: 0, limited: 1 }, prefix: true, validate: true
  end
end
