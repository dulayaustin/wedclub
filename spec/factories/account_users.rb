FactoryBot.define do
  factory :account_user do
    association :account
    association :user

    trait :owner do
      owner { true }
    end
  end
end
