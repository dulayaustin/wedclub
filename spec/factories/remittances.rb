FactoryBot.define do
  factory :remittance do
    association :payable, factory: :event_supplier

    amount         { 100.00 }
    paid_at        { Date.current }
    payment_method { :cash }
    paid_by        { nil }
    reference      { nil }
    notes          { nil }

    trait :with_term do
      transient do
        term { nil }
      end

      payment_term { term || create(:payment_term, payable: payable) }
    end
  end
end
