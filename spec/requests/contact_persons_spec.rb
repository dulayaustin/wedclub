require "rails_helper"

RSpec.describe "ContactPersons", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)            { create(:user) }
  let!(:account)        { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)          { create(:event, account: account) }
  let!(:event_supplier) { create(:event_supplier, event: event, name: "Bloom Florists") }
  let!(:event_venue)    { create(:event_venue, event: event, name: "Grand Ballroom") }

  let(:turbo_headers) { { "Accept" => "text/vnd.turbo-stream.html" } }

  before do
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "POST /event_suppliers/:event_supplier_id/contact_persons" do
    it "creates the person with channels and refreshes the scoped list" do
      post event_supplier_contact_persons_path(event_supplier),
        params: {
          contact_person: {
            name:                        "Maria Santos",
            role:                        "Lead Coordinator",
            is_primary:                  "1",
            contact_channels_attributes: {
              "0" => { channel_type: "phone",     value: "+63 917 555 1234" },
              "1" => { channel_type: "instagram", value: "@mariablooms" }
            }
          },
          scope: "event-supplier-contacts-#{event_supplier.id}-row"
        },
        headers: turbo_headers

      expect(response).to have_http_status(:success)

      person = event_supplier.contact_persons.sole
      expect(person.name).to eq("Maria Santos")
      expect(person.role).to eq("Lead Coordinator")
      expect(person).to be_is_primary
      expect(person.contact_channels.map(&:value))
        .to contain_exactly("+63 917 555 1234", "@mariablooms")

      expect(response.body).to include(%(id="event-supplier-contacts-#{event_supplier.id}-row-list"))
      expect(response.body).to include("Maria Santos")
    end

    it "falls back to a default scope when none is submitted" do
      post event_supplier_contact_persons_path(event_supplier),
        params:  { contact_person: { name: "No Scope" } },
        headers: turbo_headers

      expect(response).to have_http_status(:success)
      expect(response.body).to include(%(id="supplier-#{event_supplier.id}-list"))
    end

    it "re-renders the add form with an error and does not create when the name is blank" do
      post event_supplier_contact_persons_path(event_supplier),
        params:  { contact_person: { name: "" }, scope: "event-supplier-contacts-#{event_supplier.id}-row" },
        headers: turbo_headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(event_supplier.contact_persons).to be_empty
      expect(response.body).to include(%(id="event-supplier-contacts-#{event_supplier.id}-row-new"))
      expect(response.body).to include("can&#39;t be blank")
    end

    it "does not create for a supplier belonging to another event" do
      other_supplier = create(:event_supplier, event: create(:event, account: create(:account)))

      post event_supplier_contact_persons_path(other_supplier),
        params: { contact_person: { name: "Intruder" } }

      expect(response).to redirect_to(event_path(event))
      expect(other_supplier.contact_persons).to be_empty
    end
  end

  describe "POST /event_venues/:event_venue_id/contact_persons" do
    it "creates the person under the venue" do
      post event_venue_contact_persons_path(event_venue),
        params: {
          contact_person: {
            name:                        "Ana Cruz",
            contact_channels_attributes: { "0" => { channel_type: "email", value: "ana@example.com" } }
          },
          scope: "event-venue-contacts-#{event_venue.id}-row"
        },
        headers: turbo_headers

      expect(response).to have_http_status(:success)
      person = event_venue.contact_persons.sole
      expect(person.name).to eq("Ana Cruz")
      expect(person.contact_channels.sole.value).to eq("ana@example.com")
      expect(response.body).to include(%(id="event-venue-contacts-#{event_venue.id}-row-list"))
    end
  end

  describe "PATCH /contact_persons/:id" do
    let!(:person) { create(:contact_person, contactable: event_supplier, name: "Old Name", role: "Agent") }
    let!(:channel) { create(:contact_channel, contact_person: person, channel_type: :phone, value: "+63 900 000 0000") }

    it "updates attributes and removes a channel marked for destruction" do
      patch contact_person_path(person),
        params: {
          contact_person: {
            name:                        "New Name",
            role:                        "Owner",
            contact_channels_attributes: { "0" => { id: channel.id, _destroy: "1" } }
          },
          scope: "event-supplier-contacts-#{event_supplier.id}-row"
        },
        headers: turbo_headers

      expect(response).to have_http_status(:success)
      expect(person.reload.name).to eq("New Name")
      expect(person.role).to eq("Owner")
      expect(person.contact_channels).to be_empty
    end

    it "re-renders the edit form with an error on invalid input" do
      patch contact_person_path(person),
        params:  { contact_person: { name: "" }, scope: "event-supplier-contacts-#{event_supplier.id}-row" },
        headers: turbo_headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(person.reload.name).to eq("Old Name")
      expect(response.body).to include(%(id="event-supplier-contacts-#{event_supplier.id}-row-person-#{person.id}"))
    end

    it "unsets the primary flag on siblings" do
      existing_primary = create(:contact_person, contactable: event_supplier, name: "Was Primary", is_primary: true)

      patch contact_person_path(person),
        params:  { contact_person: { name: "Old Name", is_primary: "1" } },
        headers: turbo_headers

      expect(person.reload).to be_is_primary
      expect(existing_primary.reload).not_to be_is_primary
    end

    it "does not update a person belonging to another event" do
      other_person = create(:contact_person, contactable: create(:event_supplier, event: create(:event, account: create(:account))))

      patch contact_person_path(other_person), params: { contact_person: { name: "Hacked" } }

      expect(response).to redirect_to(event_path(event))
      expect(other_person.reload.name).not_to eq("Hacked")
    end
  end

  describe "DELETE /contact_persons/:id" do
    let!(:person) { create(:contact_person, contactable: event_supplier, name: "Remove Me") }

    it "destroys the person and its channels, then refreshes the list" do
      create(:contact_channel, contact_person: person)

      expect {
        delete contact_person_path(person),
          params:  { scope: "event-supplier-contacts-#{event_supplier.id}-row" },
          headers: turbo_headers
      }.to change(ContactPerson, :count).by(-1).and change(ContactChannel, :count).by(-1)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("No contacts yet.")
    end

    it "does not destroy a person belonging to another event" do
      other_person = create(:contact_person, contactable: create(:event_supplier, event: create(:event, account: create(:account))))

      expect { delete contact_person_path(other_person) }.not_to change(ContactPerson, :count)
      expect(response).to redirect_to(event_path(event))
    end
  end
end
