require "rails_helper"

RSpec.describe "EventSuppliers contacts", type: :system, js: true do
  let(:user)     { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)   { create(:event, account: account, event_date: Date.new(2026, 12, 1)) }

  let!(:supplier) { create(:event_supplier, event: event, name: "Bloom & Co") }

  let(:scope)   { "event-supplier-contacts-#{supplier.id}-row" }
  let(:list_id) { "##{scope}-list" }

  before do
    sign_in_as(user)
    select_account(account)
  end

  def open_contacts_sheet
    visit event_suppliers_path
    click_contacts_trigger
  end

  def click_contacts_trigger
    within("#event-supplier-row-#{supplier.id}") { click_button "Contact Persons" }
  end

  def close_contacts_sheet
    find("button[data-action*='ruby-ui--sheet-content#close']").click
    expect(page).to have_no_css(list_id)
  end

  def fill_channel(row, type:, phone: nil, text: nil)
    within(row) do
      find("select[name*='[channel_type]']").find("option[value='#{type}']").select_option
      find("input[data-contact-channel-target='number']").set(phone) if phone
      find("input[data-contact-channel-target='text']").set(text) if text
    end
  end

  it "adds a contact person with multiple channels from the sheet's modal" do
    open_contacts_sheet

    within(list_id) do
      expect(page).to have_text("No contacts yet.")
      click_button "Add Contact Person"
    end

    within("form##{scope}-new") do
      fill_in "#{scope}-new_name", with: "Maria Santos"
      fill_in "#{scope}-new_role", with: "Lead Coordinator"
      check "Primary contact"

      click_button "Add Channel"
      channel_rows = all("[data-nested-form-target='row']")
      fill_channel(channel_rows[0], type: "phone", phone: "917 555 1234")
      fill_channel(channel_rows[1], type: "instagram", text: "@mariablooms")

      click_button "Add Contact"
    end

    expect(page).to have_no_css("form##{scope}-new")
    within(list_id) do
      expect(page).to have_text("Maria Santos")
      expect(page).to have_text("Lead Coordinator")
      expect(page).to have_text("Primary")
    end

    person = supplier.contact_persons.sole
    expect(person.name).to eq("Maria Santos")
    expect(person).to be_is_primary
    expect(person.contact_channels.map(&:channel_type)).to contain_exactly("phone", "instagram")
    expect(person.contact_channels.find(&:channel_type_phone?).value).to eq("+63 917 555 1234")
    expect(person.contact_channels.find(&:channel_type_instagram?).value).to eq("@mariablooms")
  end

  it "edits a persisted contact person and removes a channel" do
    person = create(:contact_person, contactable: supplier, name: "Existing Contact", role: "Agent")
    create(:contact_channel, contact_person: person, channel_type: :phone, value: "+63 900 000 0000")
    create(:contact_channel, contact_person: person, channel_type: :email, value: "hello@example.com")

    open_contacts_sheet

    within(list_id) { find("button[aria-label='Edit contact person']").click }

    form_id = "#{scope}-person-#{person.id}"
    within("form##{form_id}") do
      fill_in "#{form_id}_role", with: "Owner"
      all("button[aria-label='Remove channel']").last.click
      click_button "Save Contact"
    end

    expect(page).to have_no_css("form##{form_id}")
    within(list_id) { expect(page).to have_text("Owner") }

    expect(person.reload.role).to eq("Owner")
    expect(person.contact_channels.map(&:value)).to eq([ "+63 900 000 0000" ])
  end

  it "deletes a contact person through the confirmation dialog" do
    create(:contact_person, contactable: supplier, name: "Remove Me")

    open_contacts_sheet

    within(list_id) { find("button[aria-label='Delete contact person']").click }
    within("[role='alertdialog']") { click_button "Delete" }

    within(list_id) { expect(page).to have_text("No contacts yet.") }
    expect(supplier.contact_persons).to be_empty
  end

  it "keeps the list current when the sheet is closed and reopened" do
    create(:contact_person, contactable: supplier, name: "Remove Me")

    open_contacts_sheet
    within(list_id) { find("button[aria-label='Delete contact person']").click }
    within("[role='alertdialog']") { click_button "Delete" }
    within(list_id) { expect(page).to have_text("No contacts yet.") }

    close_contacts_sheet
    click_contacts_trigger
    within(list_id) { expect(page).to have_text("No contacts yet.") }

    within(list_id) { click_button "Add Contact Person" }
    within("form##{scope}-new") do
      fill_in "#{scope}-new_name", with: "Maria Santos"
      fill_channel(find("[data-nested-form-target='row']"), type: "phone", phone: "917 555 1234")
      click_button "Add Contact"
    end
    within(list_id) { expect(page).to have_text("Maria Santos") }

    close_contacts_sheet
    click_contacts_trigger
    within(list_id) { expect(page).to have_text("Maria Santos") }
  end

  it "keeps the modal open and shows an error when the name is blank" do
    open_contacts_sheet

    within(list_id) { click_button "Add Contact Person" }

    within("form##{scope}-new") do
      fill_in "#{scope}-new_role", with: "No name given"
      click_button "Add Contact"
    end

    expect(page).to have_css("form##{scope}-new")
    expect(page).to have_text("can't be blank")
    expect(supplier.contact_persons).to be_empty
  end

  it "refreshes the read-only show-page card after a change made in the sheet" do
    person = create(:contact_person, contactable: supplier, name: "Maria Santos", role: "Agent")
    create(:contact_channel, contact_person: person, channel_type: :email, value: "maria@example.com")

    visit event_supplier_path(supplier)
    expect(page).to have_link("maria@example.com", href: "mailto:maria@example.com")

    header_scope = "event-supplier-contacts-#{supplier.id}-desktop"
    click_button "Contact Persons"
    within("##{header_scope}-list") { find("button[aria-label='Edit contact person']").click }

    form_id = "#{header_scope}-person-#{person.id}"
    within("form##{form_id}") do
      fill_in "#{form_id}_role", with: "Owner"
      click_button "Save Contact"
    end

    expect(page).to have_css("#event-supplier-show-content-#{supplier.id}", text: "Owner")
    expect(person.reload.role).to eq("Owner")
  end
end
