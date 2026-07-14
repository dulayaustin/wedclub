require "rails_helper"

RSpec.describe Remittance, type: :model do
  describe "associations" do
    it { should belong_to(:payable) }
    it { should belong_to(:payment_term).optional }
  end

  describe "#currency" do
    it "delegates through the payable to the account currency" do
      account = create(:account, currency: "JPY")
      event = create(:event, account: account)
      event_venue = create(:event_venue, event: event)
      payment = create(:remittance, payable: event_venue)
      expect(payment.currency).to eq("JPY")
    end
  end

  describe "validations" do
    subject { build(:remittance) }

    it { should validate_presence_of(:amount) }
    it { should validate_presence_of(:paid_at) }

    it "requires a payment_method" do
      payment = build(:remittance, payment_method: nil)
      expect(payment).not_to be_valid
      expect(payment.errors[:payment_method]).to be_present
    end

    it "is valid with a payment_method" do
      expect(build(:remittance, payment_method: :cash)).to be_valid
    end

    it "rejects zero amount" do
      payment = build(:remittance, amount: 0)
      expect(payment).not_to be_valid
      expect(payment.errors[:amount]).to be_present
    end

    it "rejects negative amount" do
      payment = build(:remittance, amount: -10)
      expect(payment).not_to be_valid
      expect(payment.errors[:amount]).to be_present
    end

    it "allows a positive amount" do
      expect(build(:remittance, amount: 1)).to be_valid
    end
  end

  describe "polymorphic payable" do
    it "attaches to an EventSupplier" do
      supplier = create(:event_supplier)
      payment  = create(:remittance, payable: supplier)
      expect(payment.payable).to eq(supplier)
    end

    it "attaches to an EventVenue" do
      venue_assignment = create(:event_venue)
      payment          = create(:remittance, payable: venue_assignment)
      expect(payment.payable).to eq(venue_assignment)
    end
  end

  describe "sync_payable_from_term" do
    it "sets payable from the payment_term when payable is missing" do
      supplier = create(:event_supplier, actual_cost: 1000)
      term     = create(:payment_term, payable: supplier)
      payment  = Remittance.new(amount: 100, paid_at: Date.current, payment_method: :cash, payment_term: term)
      expect(payment).to be_valid
      expect(payment.payable).to eq(supplier)
    end

    it "does not overwrite payable when already set" do
      supplier = create(:event_supplier)
      term     = create(:payment_term, payable: supplier)
      payment  = build(:remittance, payable: supplier, payment_term: term, amount: 50)
      expect(payment).to be_valid
      expect(payment.payable).to eq(supplier)
    end
  end

  describe "payment_term_matches_payable" do
    it "is invalid when payment_term belongs to a different payable" do
      supplier_a = create(:event_supplier)
      supplier_b = create(:event_supplier)
      term_b     = create(:payment_term, payable: supplier_b)
      payment    = build(:remittance, payable: supplier_a, payment_term: term_b)
      expect(payment).not_to be_valid
      expect(payment.errors[:payment_term]).to be_present
    end
  end

  describe "receipt attachment" do
    let(:supplier) { create(:event_supplier) }

    it "accepts a PNG receipt" do
      payment = build(:remittance, payable: supplier)
      payment.receipt.attach(io: StringIO.new("png"), filename: "r.png", content_type: "image/png")
      expect(payment).to be_valid
    end

    it "accepts a PDF receipt" do
      payment = build(:remittance, payable: supplier)
      payment.receipt.attach(io: StringIO.new("%PDF"), filename: "r.pdf", content_type: "application/pdf")
      expect(payment).to be_valid
    end

    it "rejects unsupported content types" do
      payment = build(:remittance, payable: supplier)
      payment.receipt.attach(io: StringIO.new("x"), filename: "r.txt", content_type: "text/plain")
      expect(payment).not_to be_valid
      expect(payment.errors[:receipt]).to be_present
    end
  end
end
