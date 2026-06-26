FactoryBot.define do
  factory :account_collaborator_invite do
    association :account
    association :inviter, factory: :user
    email { Faker::Internet.unique.email }
    role { :coordinator }
    expires_at { 14.days.from_now }

    trait :accepted do
      accepted_at { Time.current }
      association :accepted_by, factory: :user
    end

    trait :expired do
      expires_at { 1.day.ago }
    end
  end
end
