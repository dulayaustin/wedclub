FactoryBot.define do
  factory :event_supplier do
    association :event

    sequence(:name) { |n| "#{Faker::Company.name} #{n}" }
    status { :prospective }
    actual_cost { nil }

    trait :booked do
      status      { :booked }
      actual_cost { 20_000 }
    end

    trait :cancelled do
      status { :cancelled }
    end

    trait :with_cost do
      actual_cost { Faker::Commerce.price(range: 100..10_000) }
    end
  end
end
