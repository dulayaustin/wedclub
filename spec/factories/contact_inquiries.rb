FactoryBot.define do
  factory :contact_inquiry do
    inquirer_type { :couple }
    name { Faker::Name.name }
    email { Faker::Internet.email }
    message { Faker::Lorem.paragraph }

    trait :vendor do
      inquirer_type { :vendor }
      company_name { Faker::Company.name }
      phone { "+63 917 123 4567" }
    end
  end
end
