FactoryBot.define do
  factory :entourage_tag do
    association :event

    name { Faker::Lorem.unique.word }
  end
end
