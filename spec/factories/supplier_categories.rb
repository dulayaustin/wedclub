FactoryBot.define do
  factory :supplier_category do
    association :event

    name { Faker::Lorem.unique.word }
  end
end
