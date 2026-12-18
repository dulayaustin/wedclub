FactoryBot.define do
  factory :event do
    association :account

    title { Faker::Lorem.word }
    event_date { Faker::Date.between(from: 1.year.ago, to: 1.year.from_now) }

    trait :with_open_rsvp_page do
      after(:create) { |event| event.create_rsvp_page!(enabled: true) }
    end
  end
end
