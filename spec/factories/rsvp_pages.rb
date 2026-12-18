FactoryBot.define do
  factory :rsvp_page do
    event { association :event, event_date: 2.months.from_now }
  end
end
