require "rails_helper"

RSpec.describe "Business account events", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:owner)    { create(:user) }
  let(:employee) { create(:user) }
  let!(:account) do
    create(:account, :business).tap do |record|
      record.account_users.create!(user: owner, role: :coordinator, owner: true)
      record.account_users.create!(user: employee, role: :coordinator, access_level: :full)
    end
  end
  let!(:assigned_event)   { create(:event, account: account, title: "Santos Wedding") }
  let!(:unassigned_event) { create(:event, account: account, title: "Reyes Wedding") }

  before { create(:event_member, event: assigned_event, user: employee) }

  def sign_in_as(user)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  def event_row_ids
    Nokogiri::HTML(response.body).css("[id^='event-row-']").map { |row| row["id"] }
  end

  def count_queries
    count = 0
    subscription = ActiveSupport::Notifications.subscribe("sql.active_record") do |_, _, _, _, payload|
      count += 1 unless payload[:name].in?([ "SCHEMA", "TRANSACTION" ]) || payload[:cached]
    end
    yield
    count
  ensure
    ActiveSupport::Notifications.unsubscribe(subscription)
  end

  describe "as the owner" do
    before { sign_in_as(owner) }

    it "lists every event in the business" do
      get events_path

      expect(response).to have_http_status(:success)
      expect(event_row_ids).to contain_exactly(
        Views::Events::Row.dom_id(assigned_event), Views::Events::Row.dom_id(unassigned_event)
      )
    end

    it "keeps the events list query count flat as events are added" do
      baseline = count_queries { get events_path }

      create_list(:event, 3, account: account).each do |event|
        create(:event_member, event: event, user: employee)
      end

      expect(count_queries { get events_path }).to eq(baseline)
    end

    it "shows the event being switched to in the sidebar on the same request" do
      get event_path(assigned_event)
      get event_path(unassigned_event)

      sidebar_event = Nokogiri::HTML(response.body).at_css("##{Views::Layouts::Sidebar::Event.current_event_dom_id}")
      expect(sidebar_event.text).to include(unassigned_event.title)
      expect(response.body).to include(%(href="#{event_path(unassigned_event)}"))
    end

    it "marks the event being viewed on the events list" do
      get event_path(unassigned_event)
      get events_path

      current_rows = Nokogiri::HTML(response.body).css("tr[aria-current='true']").map { |row| row["id"] }
      expect(current_rows).to eq([ Views::Events::Row.dom_id(unassigned_event) ])
    end

    it "creates an event" do
      expect {
        post events_path, params: { event: { title: "Cruz Wedding", event_date: "2027-02-14" } }, as: :turbo_stream
      }.to change(account.events, :count).by(1)

      expect(response.body).to include("Cruz Wedding")
      expect(response.body).to include("Event added.")
    end

    it "keeps the sheet open when the title is blank" do
      post events_path, params: { event: { title: "" } }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "assigns an employee to an event" do
      expect {
        post event_members_path(unassigned_event), params: { event_member: { user_id: employee.id } }, as: :turbo_stream
      }.to change(unassigned_event.event_members, :count).by(1)

      expect(unassigned_event.event_members.sole.user).to eq(employee)
    end

    it "does not assign someone outside the business" do
      outsider = create(:user)

      expect {
        post event_members_path(unassigned_event), params: { event_member: { user_id: outsider.id } }, as: :turbo_stream
      }.not_to change(EventMember, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "removes an employee from an event" do
      expect {
        delete event_member_path(assigned_event, employee), as: :turbo_stream
      }.to change(assigned_event.event_members, :count).by(-1)
    end
  end

  describe "as an employee" do
    before { sign_in_as(employee) }

    it "lists only assigned events" do
      get events_path

      expect(event_row_ids).to eq([ Views::Events::Row.dom_id(assigned_event) ])
    end

    it "follows the access level the owner sets on their account membership" do
      account.account_users.find_by(user: employee).update!(access_level: :limited)

      get event_path(assigned_event)
      get budget_plan_path

      expect(response).to redirect_to(event_path(assigned_event))
    end

    it "opens an assigned event" do
      get event_path(assigned_event)

      expect(response).to have_http_status(:success)
    end

    it "cannot open an unassigned event" do
      get event_path(unassigned_event)

      expect(response).to redirect_to(events_path)
    end

    it "lands on the assigned event's resources even if the session points elsewhere" do
      get event_path(assigned_event)
      get guests_path

      expect(response).to have_http_status(:success)
    end

    it "cannot create events" do
      expect {
        post events_path, params: { event: { title: "Sneaky Wedding" } }
      }.not_to change(Event, :count)
    end

    it "cannot assign team members" do
      expect {
        post event_members_path(unassigned_event), params: { event_member: { user_id: employee.id } }
      }.not_to change(EventMember, :count)
    end

    it "enters the account on the events list when not assigned to anything" do
      EventMember.delete_all

      post account_session_path, params: { account_id: account.id }

      expect(response).to redirect_to(events_path)
    end

    it "is sent to the events list when not assigned to anything" do
      EventMember.delete_all

      get guests_path

      expect(response).to redirect_to(events_path)
    end
  end

  describe "as an owner with no events yet" do
    before do
      Event.where(account: account).destroy_all
      sign_in_as(owner)
    end

    it "enters the account on the events list" do
      post account_session_path, params: { account_id: account.id }

      expect(response).to redirect_to(events_path)
    end

    it "shows the empty events list with the add action" do
      get events_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include(Views::Events::EmptyRow.dom_id)
      expect(response.body).to include("Add Event")
    end

    it "sends event pages to the events list" do
      get guests_path

      expect(response).to redirect_to(events_path)
      expect(flash[:alert]).to eq("Add your first event to get started.")
    end

    it "opens the settings members panel" do
      get settings_path(panel: "members")

      expect(response).to have_http_status(:success)
      expect(response.body).not_to include("Guest Categories")
    end
  end

  describe "in a couple account" do
    let(:bride) { create(:user) }
    let!(:couple_account) do
      create(:account).tap { |record| record.account_users.create!(user: bride, role: :bride, owner: true) }
    end

    before do
      create(:event, account: couple_account)
      sign_in bride
      post account_session_path, params: { account_id: couple_account.id }
    end

    it "keeps the plain event sidebar without the Viewing block or All Events" do
      get event_path(couple_account.events.sole)

      document = Nokogiri::HTML(response.body)
      expect(document.at_css("##{Views::Layouts::Sidebar::Event.current_event_dom_id}")).to be_nil
      expect(document.css("a[href='#{events_path}']")).to be_empty
    end

    it "does not allow creating more events" do
      expect {
        post events_path, params: { event: { title: "Second Wedding" } }
      }.not_to change(Event, :count)
    end
  end
end
