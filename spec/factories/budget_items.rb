FactoryBot.define do
  factory :budget_item do
    association :event

    venue_role { :ceremony }
    allocated_cost { 50_000 }

    trait :for_supplier_category do
      venue_role { nil }
      supplier_category { association :supplier_category, event: event }
    end
  end
end
