FactoryBot.define do
  factory :notification do
    association :user
    association :activity

    # Denormalized from the activity; override explicitly only to test scoping.
    account { activity.account }

    trait :read do
      read_at { Time.current }
    end
  end
end
