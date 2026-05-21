require "rails_helper"

RSpec.describe EventSupplier, type: :model do
  describe "associations" do
    it { should belong_to(:event) }
    it { should belong_to(:supplier_category).optional }
    it { should have_many(:payment_terms).dependent(:destroy) }
  end

  describe "payment terms" do
    it "destroys associated payment terms when destroyed" do
      supplier = create(:event_supplier)
      create(:payment_term, payable: supplier)
      expect { supplier.destroy }.to change(PaymentTerm, :count).by(-1)
    end

    it "accepts nested attributes for payment terms" do
      supplier = create(:event_supplier, actual_cost: 1000)
      supplier.update!(payment_terms_attributes: [
        { description: "Deposit", amount_type: "percentage", amount_value: 500, percentage: 50,
          offset_value: 1, offset_unit: "months", offset_direction: "before", anchor: "event_date" }
      ])
      expect(supplier.payment_terms.size).to eq(1)
      expect(supplier.payment_terms.first.description).to eq("Deposit")
    end
  end

  describe "enums" do
    it do
      should define_enum_for(:status)
        .with_values({ prospective: 0, booked: 1, cancelled: 2 })
        .with_prefix
    end
  end

  describe "validations" do
    subject { create(:event_supplier) }

    it { should validate_presence_of(:name) }

    it "enforces uniqueness of name scoped to event" do
      event = create(:event)
      create(:event_supplier, event: event, name: "Bloom Florists")
      duplicate = build(:event_supplier, event: event, name: "Bloom Florists")
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to be_present
    end

    it "allows the same name on different events" do
      event1 = create(:event)
      event2 = create(:event)
      create(:event_supplier, event: event1, name: "Bloom Florists")
      other = build(:event_supplier, event: event2, name: "Bloom Florists")
      expect(other).to be_valid
    end

    it "validates numericality of actual_cost when present" do
      es = build(:event_supplier, actual_cost: -1)
      expect(es).not_to be_valid
      expect(es.errors[:actual_cost]).to be_present
    end

    it "allows nil actual_cost" do
      es = build(:event_supplier, actual_cost: nil)
      expect(es).to be_valid
    end

    it "allows zero actual_cost" do
      es = build(:event_supplier, actual_cost: 0)
      expect(es).to be_valid
    end
  end

  describe "status timestamp callbacks" do
    context "when status changes to booked" do
      it "sets booked_at" do
        es = create(:event_supplier, status: :prospective)
        expect { es.update!(status: :booked) }.to change { es.reload.booked_at }.from(nil)
      end

      it "does not set cancelled_at" do
        es = create(:event_supplier, status: :prospective)
        es.update!(status: :booked)
        expect(es.reload.cancelled_at).to be_nil
      end
    end

    context "when status changes to cancelled" do
      it "sets cancelled_at" do
        es = create(:event_supplier, status: :prospective)
        expect { es.update!(status: :cancelled) }.to change { es.reload.cancelled_at }.from(nil)
      end

      it "does not set booked_at" do
        es = create(:event_supplier, status: :prospective)
        es.update!(status: :cancelled)
        expect(es.reload.booked_at).to be_nil
      end
    end

    context "when status does not change" do
      it "does not overwrite booked_at on re-save" do
        es = create(:event_supplier, status: :prospective)
        es.update!(status: :booked)
        original_booked_at = es.reload.booked_at

        es.update!(name: "Updated Name")
        expect(es.reload.booked_at).to eq(original_booked_at)
      end
    end

    context "on initial create with status: :booked" do
      it "sets booked_at at creation" do
        es = create(:event_supplier, status: :booked)
        expect(es.reload.booked_at).not_to be_nil
      end
    end

    context "with a user-supplied booked_at" do
      it "preserves the provided booked_at when transitioning to booked" do
        chosen   = 3.days.ago.change(usec: 0)
        es       = create(:event_supplier, status: :prospective)
        es.update!(status: :booked, booked_at: chosen)
        expect(es.reload.booked_at).to be_within(1.second).of(chosen)
      end

      it "preserves the provided booked_at when created already booked" do
        chosen = 1.week.ago.change(usec: 0)
        es     = create(:event_supplier, status: :booked, booked_at: chosen)
        expect(es.reload.booked_at).to be_within(1.second).of(chosen)
      end

      it "allows editing booked_at on an already-booked record" do
        es     = create(:event_supplier, status: :booked)
        chosen = 2.days.ago.change(usec: 0)
        es.update!(booked_at: chosen)
        expect(es.reload.booked_at).to be_within(1.second).of(chosen)
      end
    end

    context "with a user-supplied cancelled_at" do
      it "preserves the provided cancelled_at when transitioning to cancelled" do
        chosen = 4.days.ago.change(usec: 0)
        es     = create(:event_supplier, status: :prospective)
        es.update!(status: :cancelled, cancelled_at: chosen)
        expect(es.reload.cancelled_at).to be_within(1.second).of(chosen)
      end
    end
  end
end
