FactoryBot.define do
  factory :email_subscription do
    association :user
    category { :monthly_reminder }

    trait :unsubscribed do
      unsubscribed_at { 1.week.ago }
    end
  end
end
