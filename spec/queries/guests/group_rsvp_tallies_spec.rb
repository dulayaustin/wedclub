require "rails_helper"

RSpec.describe Guests::GroupRsvpTallies do
  let(:event) { create(:event) }
  let(:guest_group) { create(:guest_group, event: event) }
  let(:named) { { allow_plus_one: true, plus_one_first_name: "Leo", plus_one_last_name: "Cruz" } }

  def tally = described_class.new(guests: event.invited_guests).call[guest_group.id]

  def add_guest(**attributes) = create(:guest, event: event, guest_group: guest_group, **attributes)

  it "is empty for a group without guests" do
    create(:guest, event: event)

    expect(tally).to have_attributes(seats: 0, attending: 0, declined: 0, no_reply: 0)
  end

  it "counts a named plus one by their own answer" do
    add_guest(rsvp_status: :attending, **named)
    add_guest(rsvp_status: :attending, **named, plus_one_rsvp_status: "declined")

    expect(tally).to have_attributes(seats: 4, attending: 3, declined: 1, no_reply: 0)
  end

  it "counts an unnamed plus one as declined once the guest replied and as no reply before" do
    add_guest(rsvp_status: :attending, allow_plus_one: true)
    add_guest(allow_plus_one: true)

    expect(tally).to have_attributes(seats: 4, attending: 1, declined: 1, no_reply: 2)
  end
end
