FactoryBot.define do
  factory :event_venue do
    association :event
    name       { Faker::Company.name }
    venue_type { EventVenue.venue_types.keys.sample }
    role       { EventVenue.roles.keys.first }
    status     { :prospective }

    trait :booked do
      status      { :booked }
      actual_cost { 20_000 }
    end

    trait :cancelled do
      status { :cancelled }
    end
  end
end
