require "rails_helper"

RSpec.describe EventVenue, type: :model do
  describe "associations" do
    it { should belong_to(:event) }
    it { should have_one(:address).dependent(:destroy) }
    it { should have_many(:payment_terms).dependent(:destroy) }
    it { should have_many(:remittances).dependent(:destroy) }
    it { should have_many(:contact_persons).dependent(:destroy) }
  end

  describe "#currency" do
    it "delegates to the account currency" do
      account = create(:account, currency: "USD")
      event = create(:event, account: account)
      event_venue = create(:event_venue, event: event)
      expect(event_venue.currency).to eq("USD")
    end
  end

  describe "actual_cost validation" do
    it "rejects a negative actual_cost" do
      event_venue = build(:event_venue, actual_cost: -1)
      expect(event_venue).not_to be_valid
      expect(event_venue.errors[:actual_cost]).to be_present
    end

    it "allows a zero actual_cost" do
      event_venue = create(:event_venue, actual_cost: 0)
      expect(event_venue).to be_valid
    end

    it "allows a nil actual_cost on a new record" do
      event_venue = build(:event_venue, actual_cost: nil)
      expect(event_venue).to be_valid
    end

    it "requires actual_cost once persisted" do
      event_venue = create(:event_venue, actual_cost: 20_000)
      event_venue.actual_cost = nil
      expect(event_venue).not_to be_valid
      expect(event_venue.errors[:actual_cost]).to be_present
    end
  end

  describe "payment terms" do
    it "destroys associated payment terms when destroyed" do
      event_venue = create(:event_venue)
      create(:payment_term, payable: event_venue)
      expect { event_venue.destroy }.to change(PaymentTerm, :count).by(-1)
    end
  end

  describe "payment helpers" do
    let(:event_venue) { create(:event_venue, actual_cost: 20_000) }

    it "destroys associated payments when destroyed" do
      create(:remittance, payable: event_venue, amount: 100)
      expect { event_venue.destroy }.to change(Remittance, :count).by(-1)
    end

    it "sums payments across direct and term-allocated entries" do
      term = create(:payment_term, payable: event_venue)
      create(:remittance, payable: event_venue, payment_term: term, amount: 7500)
      create(:remittance, payable: event_venue, amount: 2500)
      expect(event_venue.paid_amount).to eq(10_000)
    end

    it "computes :paid status when total is reached" do
      create(:remittance, payable: event_venue, amount: 20_000)
      expect(event_venue.payment_status).to eq(:paid)
    end

    it "returns :unpaid with no payments" do
      expect(event_venue.payment_status).to eq(:unpaid)
    end
  end

  describe "enums" do
    it do
      should define_enum_for(:venue_type)
        .with_values({ church: 0, garden: 1, beach: 2, hall: 3, hotel: 4 })
        .with_prefix
    end

    it { should define_enum_for(:role).with_values({ ceremony: 0, reception: 1 }).with_prefix }

    it do
      should define_enum_for(:status)
        .with_values({ prospective: 0, booked: 1, cancelled: 2 })
        .with_prefix
    end
  end

  describe "validations" do
    subject { create(:event_venue) }

    it { should validate_presence_of(:role) }
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:venue_type) }

    it "enforces uniqueness of role scoped to event" do
      event = create(:event)
      create(:event_venue, event: event, role: :ceremony)
      duplicate = build(:event_venue, event: event, role: :ceremony)
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:role]).to be_present
    end

    context "when end_at is before start_at" do
      it "is invalid" do
        event_venue = build(:event_venue, start_at: 1.hour.from_now, end_at: 30.minutes.from_now)
        expect(event_venue).not_to be_valid
        expect(event_venue.errors[:end_at]).to include("must be after start time")
      end
    end

    context "when end_at is after start_at" do
      it "is valid" do
        event_venue = build(:event_venue, start_at: 1.hour.from_now, end_at: 2.hours.from_now)
        expect(event_venue).to be_valid
      end
    end

    context "when start_at and end_at are both blank" do
      it "is valid" do
        event_venue = build(:event_venue, start_at: nil, end_at: nil)
        expect(event_venue).to be_valid
      end
    end

    context "when status is booked" do
      it "requires booked_at (auto-filled by callback so it stays valid)" do
        event_venue = build(:event_venue, status: :booked, actual_cost: 20_000, booked_at: nil)
        expect(event_venue).to be_valid
        expect(event_venue.booked_at).not_to be_nil
      end
    end

    context "when status is prospective" do
      it "does not require actual_cost" do
        event_venue = build(:event_venue, status: :prospective, actual_cost: nil)
        expect(event_venue).to be_valid
      end
    end
  end

  describe "status timestamp callbacks" do
    context "when status changes to booked" do
      it "sets booked_at" do
        ev = create(:event_venue, status: :prospective, actual_cost: 20_000)
        expect { ev.update!(status: :booked) }.to change { ev.reload.booked_at }.from(nil)
      end

      it "does not set cancelled_at" do
        ev = create(:event_venue, status: :prospective, actual_cost: 20_000)
        ev.update!(status: :booked)
        expect(ev.reload.cancelled_at).to be_nil
      end
    end

    context "when status changes to cancelled" do
      it "sets cancelled_at" do
        ev = create(:event_venue, status: :prospective, actual_cost: 20_000)
        expect { ev.update!(status: :cancelled) }.to change { ev.reload.cancelled_at }.from(nil)
      end

      it "does not set booked_at" do
        ev = create(:event_venue, status: :prospective, actual_cost: 20_000)
        ev.update!(status: :cancelled)
        expect(ev.reload.booked_at).to be_nil
      end
    end

    context "when status does not change" do
      it "does not overwrite booked_at on re-save" do
        ev = create(:event_venue, status: :prospective, actual_cost: 20_000)
        ev.update!(status: :booked)
        original_booked_at = ev.reload.booked_at

        ev.update!(notes: "Updated notes")
        expect(ev.reload.booked_at).to eq(original_booked_at)
      end
    end

    context "on initial create with status: :booked" do
      it "sets booked_at at creation" do
        ev = create(:event_venue, status: :booked, actual_cost: 20_000)
        expect(ev.reload.booked_at).not_to be_nil
      end
    end

    context "with a user-supplied booked_at" do
      it "preserves the provided booked_at when transitioning to booked" do
        chosen = 3.days.ago.change(usec: 0)
        ev     = create(:event_venue, status: :prospective, actual_cost: 20_000)
        ev.update!(status: :booked, booked_at: chosen)
        expect(ev.reload.booked_at).to be_within(1.second).of(chosen)
      end

      it "preserves the provided booked_at when created already booked" do
        chosen = 1.week.ago.change(usec: 0)
        ev     = create(:event_venue, status: :booked, booked_at: chosen, actual_cost: 20_000)
        expect(ev.reload.booked_at).to be_within(1.second).of(chosen)
      end

      it "allows editing booked_at on an already-booked record" do
        ev     = create(:event_venue, status: :booked, actual_cost: 20_000)
        chosen = 2.days.ago.change(usec: 0)
        ev.update!(booked_at: chosen)
        expect(ev.reload.booked_at).to be_within(1.second).of(chosen)
      end
    end

    context "with a user-supplied cancelled_at" do
      it "preserves the provided cancelled_at when transitioning to cancelled" do
        chosen = 4.days.ago.change(usec: 0)
        ev     = create(:event_venue, status: :prospective, actual_cost: 20_000)
        ev.update!(status: :cancelled, cancelled_at: chosen)
        expect(ev.reload.cancelled_at).to be_within(1.second).of(chosen)
      end
    end
  end

  describe "attachment limits" do
    let(:event_venue) { create(:event_venue, :booked) }

    def attach_contracts(count)
      count.times do |index|
        event_venue.contracts.attach(io: StringIO.new("bytes"), filename: "f#{index}.png", content_type: "image/png")
      end
    end

    it "reports every slot as free when nothing is attached" do
      expect(event_venue.remaining_attachment_slots(:contracts)).to eq(Payable::MAX_ATTACHMENTS)
      expect(event_venue).not_to be_attachment_limit_reached(:contracts)
    end

    it "counts persisted attachments against the limit" do
      attach_contracts(3)

      expect(event_venue.persisted_attachments(:contracts).size).to eq(3)
      expect(event_venue.remaining_attachment_slots(:contracts)).to eq(2)
      expect(event_venue).not_to be_attachment_limit_reached(:contracts)
    end

    it "reports the limit as reached at the maximum" do
      attach_contracts(Payable::MAX_ATTACHMENTS)

      expect(event_venue.remaining_attachment_slots(:contracts)).to eq(0)
      expect(event_venue).to be_attachment_limit_reached(:contracts)
    end

    it "tracks each collection independently" do
      attach_contracts(Payable::MAX_ATTACHMENTS)

      expect(event_venue).to be_attachment_limit_reached(:contracts)
      expect(event_venue).not_to be_attachment_limit_reached(:packages)
    end
  end
end
