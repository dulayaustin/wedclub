FactoryBot.define do
  factory :contact_person do
    association :contactable, factory: :event_supplier

    name { Faker::Name.name }
    role { "Coordinator" }

    trait :primary do
      is_primary { true }
    end

    trait :with_channels do
      after(:build) do |person|
        person.contact_channels << build(:contact_channel, :mobile, contact_person: person)
        person.contact_channels << build(:contact_channel, :instagram, contact_person: person)
      end
    end
  end
end
