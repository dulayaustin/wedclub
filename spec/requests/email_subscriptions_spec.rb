require "rails_helper"

RSpec.describe "Email subscriptions", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)    { create(:user) }
  let(:account) { create(:account) }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  def toggle(category, subscribed:, format: :turbo_stream)
    patch email_subscription_path(category),
          params: { email_subscription: { subscribed: subscribed ? "1" : "0" } },
          as: format
  end

  describe "PATCH /email_subscriptions/:category" do
    it "unsubscribes the signed-in user from that category, replaces the row and toasts" do
      toggle("promotion", subscribed: false)

      expect(response.media_type).to eq(Mime[:turbo_stream].to_s)
      expect(response.body).to include(%(target="email-preference-promotion"))
      expect(response.body).to include("You won&#39;t receive promotions and offers.")
      expect(user.email_subscriptions.promotion.sole).not_to be_subscribed
    end

    it "resubscribes" do
      create(:email_subscription, :unsubscribed, user: user, category: :news)

      toggle("news", subscribed: true)

      expect(user.email_subscriptions.news.sole).to be_subscribed
    end

    it "only changes the signed-in user's preference" do
      other_subscription = create(:email_subscription, user: create(:user), category: :promotion)

      toggle("promotion", subscribed: false)

      expect(other_subscription.reload).to be_subscribed
    end

    it "redirects with a notice over plain HTML" do
      patch email_subscription_path("monthly_reminder"), params: { email_subscription: { subscribed: "0" } }

      expect(response).to have_http_status(:redirect)
      expect(flash[:notice]).to eq("You won't receive monthly event reminders.")
    end

    it "404s for an unknown category" do
      toggle("spam", subscribed: false)

      expect(response).to have_http_status(:not_found)
      expect(EmailSubscription.count).to eq(0)
    end

    it "requires sign in" do
      sign_out user

      toggle("promotion", subscribed: false, format: :html)

      expect(response).to have_http_status(:redirect)
      expect(EmailSubscription.count).to eq(0)
    end
  end
end
