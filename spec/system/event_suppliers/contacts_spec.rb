require "rails_helper"

RSpec.describe "EventSuppliers contacts", type: :system, js: true do
  let(:user)     { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)   { create(:event, account: account, event_date: Date.new(2026, 12, 1)) }

  # Person rows carry their own nested-form controller (for channels); channel
  # rows do not. This lets us tell the two nesting levels apart.
  PERSON_ROW  = "[data-nested-form-target='row'][data-controller~='nested-form']"
  CHANNEL_ROW = "[data-nested-form-target='row']:not([data-controller])"

  before do
    sign_in_as(user)
    select_account(account)
  end

  it "adds a supplier with a contact person and multiple channels" do
    visit event_suppliers_path
    click_button "Add Supplier"

    within("form#event-supplier-add-form") do
      fill_in "event_supplier_name", with: "Bloom & Co"

      click_button "Contacts"
      click_button "Add Contact Person"

      within(first(PERSON_ROW)) do
        find("input[name*='[name]']").set("Maria Santos")
        find("input[name*='[role]']").set("Lead Coordinator")
        check "Primary contact"

        click_button "Add Channel"

        channel_rows = all(CHANNEL_ROW)
        within(channel_rows[0]) do
          find("select[name*='[channel_type]']").find("option[value='phone']").select_option
          # Phone channel: default dial code (+63) + national number.
          find("input[data-contact-channel-target='number']").set("917 555 1234")
        end
        within(channel_rows[1]) do
          find("select[name*='[channel_type]']").find("option[value='instagram']").select_option
          # Non-phone channel: plain text value.
          find("input[data-contact-channel-target='text']").set("@mariablooms")
        end
      end

      click_button "Add Supplier"
    end

    expect(page).to have_css("td", text: "Bloom & Co")

    supplier = event.event_suppliers.find_by(name: "Bloom & Co")
    expect(supplier.contact_persons.size).to eq(1)

    person = supplier.contact_persons.first
    expect(person.name).to eq("Maria Santos")
    expect(person.role).to eq("Lead Coordinator")
    expect(person).to be_is_primary
    expect(person.contact_channels.size).to eq(2)
    expect(person.contact_channels.map(&:channel_type)).to contain_exactly("phone", "instagram")
    expect(person.contact_channels.find(&:channel_type_phone?).value).to eq("+63 917 555 1234")
    expect(person.contact_channels.find(&:channel_type_instagram?).value).to eq("@mariablooms")
  end

  it "removes a persisted channel on edit" do
    supplier = create(:event_supplier, event: event, name: "Catering Co", actual_cost: 20_000)
    person   = create(:contact_person, contactable: supplier, name: "Existing Contact")
    create(:contact_channel, contact_person: person, channel_type: :phone, value: "+63 900 000 0000")
    create(:contact_channel, contact_person: person, channel_type: :email, value: "hello@example.com")

    visit event_suppliers_path
    within("#event-supplier-row-#{supplier.id}") { click_button "Edit" }

    within("form#event-supplier-edit-form-#{supplier.id}") do
      # Both the Contacts and the person's Channels accordions are open by
      # default when there are persisted records, so no toggling is needed.
      within(first(PERSON_ROW)) do
        within(all(CHANNEL_ROW).last) { click_button "Remove" }
      end

      click_button "Update Supplier"
    end

    expect(page).to have_css("td", text: "Catering Co")
    expect(person.reload.contact_channels.size).to eq(1)
    expect(person.contact_channels.first).to be_channel_type_phone
  end
end
