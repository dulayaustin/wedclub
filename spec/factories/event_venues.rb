FactoryBot.define do
  factory :event_venue do
    association :event
    association :venue
    role { EventVenue.roles.keys.first }
    status { :prospective }

    trait :booked do
      status { :booked }
    end

    trait :cancelled do
      status { :cancelled }
    end
  end
end
