require 'rails_helper'

RSpec.describe "Session cookie", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }

  it "never times out an idle session" do
    expect(User.devise_modules).not_to include(:timeoutable)
    expect(Rails.application.config.session_options).not_to have_key(:expire_after)
  end

  it "ends the session when the browser closes for users who did not opt in" do
    sign_in user
    get root_path

    expect(session_cookie_header).not_to match(/expires=/i)
  end

  it "remembers an opted-in user for 30 days, sliding" do
    expect(Devise.remember_for).to eq(30.days)
    expect(Devise.extend_remember_period).to be(true)
  end

  it "restores a remembered user, and their account, after the session cookie is gone" do
    account = create(:account).tap { |record| record.account_users.create!(user: user, owner: true) }
    event = create(:event, account: account)

    post user_session_path, params: {
      user: { email: user.email, password: user.password, remember_me: "1" }
    }
    expect(remember_cookie).to be_present

    reset_session_cookie
    get event_path(event)

    expect(response).to have_http_status(:success)
    expect(session[:account_id]).to eq(account.id)
  end

  it "does not restore a user who did not tick remember me" do
    post user_session_path, params: {
      user: { email: user.email, password: user.password, remember_me: "0" }
    }
    expect(remember_cookie).to be_blank

    reset_session_cookie
    get account_session_path

    expect(response).to redirect_to(new_user_session_path)
  end

  def session_cookie_header
    Array(response.headers["set-cookie"])
      .flat_map { |header| header.split("\n") }
      .find { |header| header.start_with?("_wedclub_session=") }
  end

  def remember_cookie
    cookies["remember_user_token"]
  end

  def reset_session_cookie
    cookies.delete("_wedclub_session")
  end
end
