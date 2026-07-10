require "rails_helper"

RSpec.describe "EventVenues payment terms", type: :system, js: true do
  let(:user)    { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)  { create(:event, account: account, event_date: Date.new(2026, 12, 1)) }

  before do
    sign_in_as(user)
    select_account(account)
  end

  it "adds and deletes a payment term via the modal" do
    venue = create(:event_venue, :booked, event: event, name: "Grand Ballroom", actual_cost: 8000)

    visit event_venues_path
    within("#event-venue-row-#{venue.id}") { click_button "Contract & Payment Terms" }

    within("#payment-terms-list-venue-#{venue.id}") { click_button "Add Payment Term" }
    within("form#payment-term-form-new-venue-#{venue.id}") do
      find("input[name*='[description]']").set("Reservation")
      find("input[name*='[amount_value]']").set("3000")
      click_button "Add Payment Term"
    end

    expect(page).to have_css("#payment-terms-list-venue-#{venue.id}", text: "Reservation")
    expect(venue.reload.payment_terms.size).to eq(1)
    expect(venue.payment_terms.first.amount_value).to eq(3000)

    within("#payment-terms-list-venue-#{venue.id}") do
      find("button[aria-label='Delete payment term']").click
    end
    within("[role='alertdialog']") { click_button "Delete" }

    expect(page).to have_css("#payment-terms-list-venue-#{venue.id}", text: "No payment terms yet.")
    expect(venue.reload.payment_terms).to be_empty
  end
end
