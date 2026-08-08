require "rails_helper"

RSpec.describe "EventVenues contacts", type: :system, js: true do
  let(:user)     { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)   { create(:event, account: account, event_date: Date.new(2026, 12, 1)) }

  before do
    sign_in_as(user)
    select_account(account)
  end

  it "adds and deletes a contact person via the sheet's modal" do
    venue   = create(:event_venue, event: event, name: "Grand Ballroom")
    scope   = "event-venue-contacts-#{venue.id}-row"
    list_id = "##{scope}-list"

    visit event_venues_path
    within("#event-venue-row-#{venue.id}") { click_button "Contact Persons" }

    within(list_id) { click_button "Add Contact Person" }
    within("form##{scope}-new") do
      fill_in "#{scope}-new_name", with: "Ana Cruz"
      fill_in "#{scope}-new_role", with: "Venue Manager"
      find("select[name*='[channel_type]']").find("option[value='phone']").select_option
      find("input[data-contact-channel-target='number']").set("917 222 3333")
      click_button "Add Contact"
    end

    expect(page).to have_css(list_id, text: "Ana Cruz")
    person = venue.reload.contact_persons.sole
    expect(person.role).to eq("Venue Manager")
    expect(person.contact_channels.sole.value).to eq("+63 917 222 3333")

    within(list_id) { find("button[aria-label='Delete contact person']").click }
    within("[role='alertdialog']") { click_button "Delete" }

    expect(page).to have_css(list_id, text: "No contacts yet.")
    expect(venue.reload.contact_persons).to be_empty
  end
end
