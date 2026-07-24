FactoryBot.define do
  factory :activity do
    association :account
    association :subject, factory: :payment_term

    actor          { nil }
    kind           { :payment_due_soon }
    title          { "Upcoming payment: Grand Ballroom" }
    body           { "Reservation — ₱10,000.00 — due Jun 6, 2026" }
    url            { "/event_venues/1" }
    reference_date { Date.current }

    trait :by_user do
      association :actor, factory: :user
    end
  end
end
