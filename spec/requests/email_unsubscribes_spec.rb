require "rails_helper"

RSpec.describe "Email unsubscribes", type: :request do
  let(:email_subscription) { create(:email_subscription, category: :monthly_reminder) }
  let(:token) { email_subscription.unsubscribe_token }

  describe "GET /unsubscribe/:token" do
    it "asks to confirm without changing anything" do
      get email_unsubscribe_path(token: token)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Monthly event reminders")
      expect(email_subscription.reload).to be_subscribed
    end

    it "404s for an unknown token" do
      get email_unsubscribe_path(token: "bogus")

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /unsubscribe/:token" do
    it "unsubscribes from that category only, without signing in" do
      other_category = create(:email_subscription, user: email_subscription.user, category: :news)

      post email_unsubscribe_path(token: token)

      expect(response).to redirect_to(email_unsubscribe_path(token: token))
      expect(email_subscription.reload).not_to be_subscribed
      expect(other_category.reload).to be_subscribed
    end
  end

  describe "DELETE /unsubscribe/:token" do
    it "resubscribes" do
      email_subscription.unsubscribe!

      delete email_unsubscribe_path(token: token)

      expect(response).to redirect_to(email_unsubscribe_path(token: token))
      expect(email_subscription.reload).to be_subscribed
    end
  end
end
