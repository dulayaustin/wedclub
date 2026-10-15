FactoryBot.define do
  factory :account do
    name { "MyString" }

    trait :business do
      kind { :business }
    end
  end
end
