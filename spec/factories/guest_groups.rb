FactoryBot.define do
  factory :guest_group do
    association :event

    sequence(:name) { |number| "Group #{number}" }
  end
end
