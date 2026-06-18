FactoryBot.define do
  factory :contact_channel do
    association :contact_person

    channel_type { :mobile }
    value { Faker::PhoneNumber.cell_phone }

    trait :mobile do
      channel_type { :mobile }
      value { Faker::PhoneNumber.cell_phone }
    end

    trait :email do
      channel_type { :email }
      value { Faker::Internet.email }
    end

    trait :instagram do
      channel_type { :instagram }
      value { "@#{Faker::Internet.username}" }
    end

    trait :whatsapp do
      channel_type { :whatsapp }
      value { Faker::PhoneNumber.cell_phone }
    end

    trait :website do
      channel_type { :website }
      value { Faker::Internet.url }
    end
  end
end
