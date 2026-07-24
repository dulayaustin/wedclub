FactoryBot.define do
  factory :checklist_group do
    association :checklist

    name { Faker::Lorem.unique.words(number: 2).join(" ").capitalize }
  end
end
