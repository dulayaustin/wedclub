FactoryBot.define do
  factory :guest_entourage_tag do
    association :guest
    entourage_tag { association :entourage_tag, event: guest.event }
  end
end
