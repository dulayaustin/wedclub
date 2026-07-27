FactoryBot.define do
  factory :guest do
    association :event
    guest_category { nil }

    first_name { Faker::Name.first_name }
    last_name { Faker::Name.last_name }
  end
end
