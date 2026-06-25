FactoryBot.define do
  factory :venue do
    name       { Faker::Company.name }
    venue_type { Venue.venue_types.keys.sample }

    # An address is optional; attach one explicitly when a spec needs it, e.g.
    # create(:venue, address: build(:address, addressable: nil, city: "Cebu"))
  end
end
