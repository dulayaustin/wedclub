require "rails_helper"

RSpec.describe RsvpReply do
  let(:guest) { create(:guest, email: "old@example.com", phone: "+63 917 000 0000") }

  def reply(**attributes) = described_class.new(guest: guest, **attributes)

  it "saves the answer and email on the guest, leaving the phone alone" do
    expect(reply(rsvp_status: "attending", email: " ANA@Example.com ").save).to be(true)

    expect(guest.reload).to have_attributes(rsvp_status: "attending", email: "ana@example.com", phone: "+63 917 000 0000")
    expect(guest.rsvp_at).to be_present
  end

  it "keeps the stored contact details when they are left blank" do
    reply(rsvp_status: "declined", email: "").save

    expect(guest.reload).to have_attributes(rsvp_status: "declined", email: "old@example.com", phone: "+63 917 000 0000")
  end

  it "ignores contact details when declining, even invalid ones" do
    expect(reply(rsvp_status: "declined", email: "nope").save).to be(true)

    expect(guest.reload).to have_attributes(rsvp_status: "declined", email: "old@example.com", phone: "+63 917 000 0000")
  end

  it "requires a known answer" do
    [ nil, "no_reply", "maybe" ].each do |answer|
      expect(reply(rsvp_status: answer).save).to be(false)
    end
    expect(guest.reload).to be_rsvp_no_reply
  end

  it "rejects an invalid email" do
    invalid_reply = reply(rsvp_status: "attending", email: "nope")

    expect(invalid_reply.save).to be(false)
    expect(invalid_reply.errors[:email]).to be_present
  end

  it "asks for contact details by default, with or without a saved RSVP page" do
    expect(reply(rsvp_status: "attending").collects_contact_details?).to be(true)

    guest.event.create_rsvp_page!(enabled: false)
    expect(reply(rsvp_status: "attending").collects_contact_details?).to be(true)
  end

  it "ignores the email, even an invalid one, when the page does not collect it" do
    guest.event.create_rsvp_page!(enabled: false, collects_contact_details: false)

    expect(reply(rsvp_status: "attending", email: "nope").save).to be(true)
    expect(guest.reload).to have_attributes(rsvp_status: "attending", email: "old@example.com", phone: "+63 917 000 0000")
  end

  it "ignores a plus-one when the guest is not allowed one" do
    reply(rsvp_status: "attending", plus_one_answer: "attending", plus_one_first_name: "Leo", plus_one_last_name: "Cruz").save

    expect(guest.reload).to have_attributes(rsvp_status: "attending", plus_one_first_name: nil)
  end

  it "refuses a second reply until the couple clears the first" do
    expect(reply(rsvp_status: "attending").save).to be(true)

    second_reply = reply(rsvp_status: "declined")
    expect(second_reply.save).to be(false)
    expect(second_reply).to be_already_replied
    expect(guest.reload).to be_rsvp_attending

    guest.update!(rsvp_status: :no_reply)
    expect(reply(rsvp_status: "declined").save).to be(true)
  end

  context "when the guest may bring a plus-one" do
    before { guest.update!(allow_plus_one: true) }

    it "requires a plus-one answer only when attending" do
      expect(reply(rsvp_status: "attending").save).to be(false)
      expect(reply(rsvp_status: "declined").save).to be(true)
    end

    it "requires both names when bringing one" do
      incomplete_reply = reply(rsvp_status: "attending", plus_one_answer: "attending", plus_one_first_name: "Leo")

      expect(incomplete_reply.save).to be(false)
      expect(incomplete_reply.errors.attribute_names).to eq([ :plus_one_last_name ])
    end

    it "keeps a plus-one as declined when the guest declines or comes alone" do
      %w[declined attending].each do |answer|
        reply(rsvp_status: "attending", plus_one_answer: "attending", plus_one_first_name: "Leo", plus_one_last_name: "Cruz").save
        guest.update!(rsvp_status: :no_reply)

        reply(rsvp_status: answer, plus_one_answer: "declined").save
        expect(guest.reload).to have_attributes(rsvp_status: answer, plus_one_full_name: "Leo Cruz")
        expect(guest.plus_one).to be_rsvp_declined
      end
    end

    it "does not create a plus-one for a guest who comes alone" do
      expect(reply(rsvp_status: "attending", plus_one_answer: "declined").save).to be(true)
      expect(guest.reload.plus_one).to be_nil
    end

    it "brings a declined plus-one back when the guest replies again with them" do
      reply(rsvp_status: "attending", plus_one_answer: "attending", plus_one_first_name: "Leo", plus_one_last_name: "Cruz").save
      guest.update!(rsvp_status: :no_reply, plus_one_rsvp_status: "declined")

      reply(rsvp_status: "attending", plus_one_answer: "attending", plus_one_first_name: "Leo", plus_one_last_name: "Cruz").save
      expect(guest.reload.plus_one).to be_rsvp_attending
    end
  end
end
