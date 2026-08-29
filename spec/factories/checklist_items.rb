FactoryBot.define do
  factory :checklist_item do
    association :checklist

    content { Faker::Lorem.sentence }
    done { false }

    trait :with_notes do
      notes { Faker::Lorem.paragraph }
    end
  end
end
