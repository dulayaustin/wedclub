require "rails_helper"

RSpec.describe BudgetItem, type: :model do
  describe "associations" do
    it { should belong_to(:event) }
    it { should belong_to(:supplier_category).optional }
  end

  describe "validations" do
    subject { build(:budget_item) }

    it { should validate_presence_of(:allocated_cost) }
    it { should validate_numericality_of(:allocated_cost).is_greater_than_or_equal_to(0) }

    it "allows only one budget line per venue role in an event" do
      existing = create(:budget_item, venue_role: :ceremony)
      duplicate = build(:budget_item, event: existing.event, venue_role: :ceremony)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:venue_role]).to be_present
    end

    it "allows the same venue role across different events" do
      create(:budget_item, venue_role: :ceremony)

      expect(build(:budget_item, venue_role: :ceremony)).to be_valid
    end

    it "allows only one budget line per supplier category" do
      existing = create(:budget_item, :for_supplier_category)
      duplicate = build(:budget_item,
        event: existing.event,
        venue_role: nil,
        supplier_category: existing.supplier_category)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:supplier_category_id]).to be_present
    end

    it "is invalid without a subject" do
      budget_item = build(:budget_item, venue_role: nil, supplier_category: nil)

      expect(budget_item).not_to be_valid
      expect(budget_item.errors[:base]).to include("Choose either a venue role or a supplier category.")
    end

    it "is invalid with both a venue role and a supplier category" do
      event = create(:event)
      budget_item = build(:budget_item,
        event: event,
        venue_role: :ceremony,
        supplier_category: create(:supplier_category, event: event))

      expect(budget_item).not_to be_valid
      expect(budget_item.errors[:base]).to include("Choose either a venue role or a supplier category.")
    end

    it "rejects a supplier category from another event" do
      budget_item = build(:budget_item,
        venue_role: nil,
        supplier_category: create(:supplier_category))

      expect(budget_item).not_to be_valid
      expect(budget_item.errors[:supplier_category]).to include("must belong to this event")
    end
  end

  describe "scopes" do
    it "separates venue lines from supplier category lines" do
      event = create(:event)
      venue_line = create(:budget_item, event: event, venue_role: :ceremony)
      supplier_line = create(:budget_item, :for_supplier_category, event: event)

      expect(event.budget_items.for_venues).to contain_exactly(venue_line)
      expect(event.budget_items.for_suppliers).to contain_exactly(supplier_line)
    end
  end

  describe "#name" do
    it "humanizes the venue role" do
      expect(build(:budget_item, venue_role: :reception).name).to eq("Reception venue")
    end

    it "uses the supplier category name" do
      event = create(:event)
      supplier_category = create(:supplier_category, event: event, name: "Photography")
      budget_item = build(:budget_item, event: event, venue_role: nil, supplier_category: supplier_category)

      expect(budget_item.name).to eq("Photography")
    end
  end

  describe "positioning" do
    it "appends each new budget line to the end" do
      event = create(:event)
      first = create(:budget_item, event: event, venue_role: :ceremony)
      second = create(:budget_item, event: event, venue_role: :reception)

      expect([ first.position, second.position ]).to eq([ 0, 1 ])
    end
  end

  describe "#currency" do
    it "comes from the account through the event" do
      event = create(:event, account: create(:account, currency: "USD"))

      expect(build(:budget_item, event: event).currency).to eq("USD")
    end
  end
end
