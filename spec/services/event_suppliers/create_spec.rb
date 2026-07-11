require "rails_helper"

RSpec.describe EventSuppliers::Create do
  let(:event)             { create(:event) }
  let(:supplier_category) { create(:supplier_category, event: event) }

  def call(params)
    described_class.new(event: event, params: params).call
  end

  describe "#call" do
    context "with valid params" do
      let(:params) { { name: "Bloom Florists", status: "prospective" } }

      it "returns a successful result" do
        expect(call(params)).to be_success
      end

      it "creates an event_supplier record" do
        expect { call(params) }.to change(EventSupplier, :count).by(1)
      end

      it "returns the persisted event_supplier" do
        result = call(params)
        expect(result.event_supplier).to be_a(EventSupplier).and be_persisted
      end

      it "associates the event_supplier with the event" do
        result = call(params)
        expect(result.event_supplier.event).to eq(event)
      end
    end

    context "with a supplier_category" do
      let(:params) { { name: "Photo Studio", supplier_category_id: supplier_category.id } }

      it "associates the supplier_category" do
        result = call(params)
        expect(result.event_supplier.supplier_category).to eq(supplier_category)
      end
    end

    context "when status is booked" do
      let(:params) { { name: "DJ Sound", status: "booked", actual_cost: 20_000 } }

      it "sets booked_at via the model callback" do
        result = call(params)
        expect(result.event_supplier.booked_at).not_to be_nil
      end
    end

    context "with invalid params — missing name" do
      let(:params) { { name: "", status: "prospective" } }

      it "returns a failed result" do
        expect(call(params)).not_to be_success
      end

      it "does not create an event_supplier" do
        expect { call(params) }.not_to change(EventSupplier, :count)
      end

      it "returns the invalid event_supplier with errors" do
        result = call(params)
        expect(result.event_supplier.errors[:name]).not_to be_empty
      end
    end

    context "with a duplicate name on the same event" do
      before { create(:event_supplier, event: event, name: "Bloom Florists") }

      let(:params) { { name: "Bloom Florists" } }

      it "returns a failed result" do
        expect(call(params)).not_to be_success
      end

      it "returns name uniqueness error" do
        result = call(params)
        expect(result.event_supplier.errors[:name]).not_to be_empty
      end
    end
  end
end
