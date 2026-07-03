FactoryBot.define do
  factory :address do
    line1   { Faker::Address.street_address }
    city    { Faker::Address.city }
    state   { Faker::Address.state }
    country { Faker::Address.country }

    # Default standalone owner. When building an address to nest under an
    # existing record, pass `addressable: nil` to skip creating a new one.
    association :addressable, factory: :event_venue
  end
end
