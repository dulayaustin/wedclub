FactoryBot.define do
  factory :supplier_category do
    sequence(:name) { |n| "#{Faker::Commerce.department(max: 1)} #{n}" }
    status { :active }
  end
end
