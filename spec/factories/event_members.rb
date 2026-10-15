FactoryBot.define do
  factory :event_member do
    association :event
    association :user
  end
end
