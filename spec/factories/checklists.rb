FactoryBot.define do
  factory :checklist do
    association :event

    name { Faker::Lorem.unique.words(number: 3).join(" ").capitalize }
  end
end
