require "rails_helper"

RSpec.describe "Notifications", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)     { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)   { create(:event, account: account) }
  let(:supplier) { create(:event_supplier, event: event) }
  let(:term)     { create(:payment_term, :fixed, payable: supplier) }

  let(:activity)     { create(:activity, account: account, subject: term) }
  let!(:notification) { create(:notification, user: user, activity: activity) }

  before do
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "PATCH /notifications/:id" do
    it "marks the notification read and follows it to the subject" do
      patch notification_path(notification)

      expect(response).to redirect_to(activity.url)
      expect(notification.reload).to be_read
    end

    it "falls back to root when the activity has no url" do
      activity.update!(url: nil)

      patch notification_path(notification)

      expect(response).to redirect_to(root_path)
      expect(notification.reload).to be_read
    end

    it "refuses to follow an off-site url" do
      activity.update!(url: "https://evil.example.com/phish")

      patch notification_path(notification)

      expect(response).to redirect_to(root_path)
    end

    it "does not mark a notification belonging to another user" do
      other = create(:notification, activity: activity)

      patch notification_path(other)

      expect(response).to have_http_status(:not_found)
      expect(other.reload).not_to be_read
    end

    it "does not mark a notification from another account" do
      other_account = create(:account).tap { |a| a.account_users.create!(user: user) }
      other = create(:notification, user: user, account: other_account)

      patch notification_path(other)

      expect(response).to have_http_status(:not_found)
      expect(other.reload).not_to be_read
    end
  end

  describe "DELETE /notifications/:id" do
    it "removes the notification and replaces the bell" do
      delete notification_path(notification), as: :turbo_stream

      expect(response).to have_http_status(:success)
      expect(response.body).to include("notification-bell")
      expect(Notification.exists?(notification.id)).to be(false)
    end

    it "leaves the shared activity in place" do
      expect { delete notification_path(notification), as: :turbo_stream }
        .not_to change(Activity, :count)
    end

    it "does not remove a notification belonging to another user" do
      other = create(:notification, activity: activity)

      delete notification_path(other), as: :turbo_stream

      expect(response).to have_http_status(:not_found)
      expect(Notification.exists?(other.id)).to be(true)
    end

    it "does not remove a notification from another account" do
      other_account = create(:account).tap { |a| a.account_users.create!(user: user) }
      other = create(:notification, user: user, account: other_account)

      delete notification_path(other), as: :turbo_stream

      expect(response).to have_http_status(:not_found)
      expect(Notification.exists?(other.id)).to be(true)
    end
  end

  describe "POST /notifications/mark_all_read" do
    it "clears every unread notification for the current account only" do
      other_account = create(:account).tap { |a| a.account_users.create!(user: user) }
      elsewhere = create(:notification, user: user, account: other_account)

      post mark_all_read_notifications_path, as: :turbo_stream

      expect(response).to have_http_status(:success)
      expect(notification.reload).to be_read
      expect(elsewhere.reload).not_to be_read
    end
  end

  describe "the bell in the layout" do
    it "renders an unread count for the current account" do
      get event_path(event)

      expect(response.body).to include("notification-bell")
      expect(response.body).to include(ERB::Util.html_escape(notification.title))
    end

    it "marks unread rows with the new-notification dot" do
      get event_path(event)
      expect(response.body).to include('aria-label="Unread"')
    end

    it "offers View and Remove in a right-click menu on each row" do
      get event_path(event)

      expect(response.body).to include("ruby-ui--context-menu")
      expect(response.body).to include("View")
      expect(response.body).to include("Remove")
      expect(response.body).to include('data-turbo-method="delete"')
    end

    it "gives each menu item an icon, with Remove styled destructively" do
      get event_path(event)

      menu = Nokogiri::HTML(response.body).at_css("[data-slot='context-menu-content']")

      expect(menu.css("svg").size).to eq(2)
      expect(menu.css("[data-variant='destructive']").map(&:text).map(&:strip)).to eq([ "Remove" ])
    end

    it "colours the dot by milestone urgency" do
      activity.update!(kind: :payment_overdue)

      get event_path(event)

      expect(response.body).to match(/bg-red-500[^>]*aria-label="Unread"/)
    end

    it "drops the dot once the notification is read" do
      notification.mark_as_read!

      get event_path(event)

      expect(response.body).to include(ERB::Util.html_escape(notification.title))
      expect(response.body).not_to include('aria-label="Unread"')
    end
  end
end
