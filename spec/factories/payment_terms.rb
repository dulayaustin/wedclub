FactoryBot.define do
  factory :payment_term do
    association :payable, factory: :event_supplier

    sequence(:position)
    description      { "Reservation" }
    amount_type      { :percentage }
    amount_value     { 50 }
    percentage       { 50 }
    offset_value     { 2 }
    offset_unit      { :months }
    offset_direction { :before }
    anchor           { :event_date }

    trait :percentage do
      amount_type  { :percentage }
      amount_value { 50 }
      percentage   { 50 }
    end

    trait :fixed do
      amount_type  { :fixed }
      amount_value { 1000 }
      percentage   { nil }
    end

    trait :before_event do
      anchor           { :event_date }
      offset_direction { :before }
    end

    trait :after_booked do
      anchor           { :booked_date }
      offset_direction { :after }
    end
  end
end
