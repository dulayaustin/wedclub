require "rails_helper"

RSpec.describe PlusOneHosting do
  let(:event) { create(:event) }
  let(:guest) do
    create(:guest, :attending, event: event, allow_plus_one: true, plus_one_rsvp_status: :attending,
           plus_one_first_name: " Leo ", plus_one_last_name: "Cruz")
  end

  it "stores the named plus-one as a guest of the same event" do
    expect(guest.reload.plus_one).to have_attributes(event: event, first_name: "Leo", last_name: "Cruz",
                                                     rsvp_status: "attending", plus_one_of: guest)
    expect(event.guests).to contain_exactly(guest, guest.plus_one)
    expect(event.invited_guests).to contain_exactly(guest)
  end

  it "has no row until somebody is named" do
    expect { create(:guest, event: event, allow_plus_one: true, plus_one_rsvp_status: :attending) }.to change(Guest, :count).by(1)
  end

  it "treats a name as a companion and no name as none" do
    named = create(:guest, :attending, event: event, allow_plus_one: true, plus_one_first_name: "Leo", plus_one_last_name: "Cruz")
    unnamed = create(:guest, :attending, event: event, allow_plus_one: true, plus_one_rsvp_status: :attending)

    expect(named).to be_plus_one_attending
    expect(named.plus_one).to be_rsvp_attending
    expect(unnamed).to be_plus_one_no_reply
    expect(event.guests.plus_ones).to contain_exactly(named.plus_one)
  end

  it "renames the same row" do
    expect { guest.update!(plus_one_first_name: "Mia") }.not_to change { guest.reload.plus_one.id }
    expect(guest.plus_one_full_name).to eq("Mia Cruz")
  end

  it "only counts the plus-one as attending while the guest attends" do
    guest.update!(rsvp_status: :declined)
    expect(guest.reload.plus_one).to be_rsvp_declined

    guest.update!(rsvp_status: :attending)
    expect(guest.reload.plus_one).to be_rsvp_attending
  end

  it "removes the row when the names are cleared or a plus-one is no longer allowed" do
    [ { plus_one_first_name: "", plus_one_last_name: "" }, { allow_plus_one: false } ].each do |change|
      guest.update!(allow_plus_one: true, plus_one_first_name: "Leo", plus_one_last_name: "Cruz")
      guest.update!(change)

      expect(guest.plus_one).to be_nil
      expect(guest.reload.plus_one).to be_nil
    end
  end

  it "is invalid with half a name" do
    expect(build(:guest, event: event, allow_plus_one: true, plus_one_first_name: "Leo")).not_to be_valid
  end

  it "goes away with the guest and with the event" do
    guest
    expect { guest.destroy! }.to change { Guest.where(event_id: event.id).count }.from(2).to(0)

    create(:guest, event: event, allow_plus_one: true, plus_one_first_name: "Leo", plus_one_last_name: "Cruz")
    event.reload.destroy!
    expect(Guest.where(event_id: event.id)).to be_empty
  end

  it "leaves the list order to invited guests" do
    guest
    expect(create(:guest, event: event).position).to eq(guest.position - 1)
  end
end
