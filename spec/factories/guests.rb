FactoryBot.define do
  factory :guest do
    association :event

    first_name { Faker::Name.first_name }
    last_name { Faker::Name.last_name }

    # guest_category is optional, so it is only built when asked for — and always
    # under the guest's own event, since categories are scoped per event.
    trait :with_category do
      guest_category { association :guest_category, event: event }
    end

    trait :attending do
      rsvp_status { :attending }
    end

    trait :declined do
      rsvp_status { :declined }
    end
  end
end
