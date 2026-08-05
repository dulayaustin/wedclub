require "rails_helper"

RSpec.describe "Financial report", type: :system, js: true do
  let(:user)     { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)   { create(:event, account: account, event_date: Date.new(2026, 12, 1)) }

  let!(:supplier) do
    create(:event_supplier, :booked, event: event, name: "Bloom Florists", actual_cost: 20_000)
  end

  before do
    create(:remittance, payable: supplier, amount: 8_000, paid_at: Date.new(2026, 6, 12),
                        payment_method: :bank_transfer, reference: "A2231")
    sign_in_as(user)
    select_account(account)
  end

  it "reaches the report from the sidebar and expands a payable to reveal its payments" do
    visit event_path(event)
    click_link "Financial Report"

    expect(page).to have_css("h1", text: "Financial Report")
    expect(page).to have_text("Bloom Florists")
    expect(page).to have_text("₱12,000.00")

    item = "#financial-report-line-event_supplier-#{supplier.id}"
    expect(page).to have_no_css("#{item}[data-ruby-ui--accordion-open-value='true']")

    within(item) { find("button", text: "Bloom Florists").click }

    expect(page).to have_css("#{item}[data-ruby-ui--accordion-open-value='true']")
    expect(page).to have_css("#{item} [data-ruby-ui--accordion-target='content'][style*='1fr']")
    within(item) do
      expect(page).to have_text("Jun 12, 2026")
      expect(page).to have_text("Bank Transfer")
      expect(page).to have_text("A2231")
    end
  end
end
