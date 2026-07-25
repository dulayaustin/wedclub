FactoryBot.define do
  factory :checklist_item do
    association :checklist

    content { Faker::Lorem.sentence }
    done { false }
  end
end
