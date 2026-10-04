require "rails_helper"

# Exercises the www (public/auth) vs app (authenticated) subdomain split. These
# specs run on lvh.me, which is one of SubdomainHost::MULTI_SURFACE_DOMAINS, so
# the split is active (unlike the default example.com host used elsewhere).
RSpec.describe "Subdomain routing", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user, password: "password123") }

  describe "public pages requested on the app subdomain" do
    before { host! "app.lvh.me" }

    it "redirects the landing page to www" do
      get "/"
      expect(response).to redirect_to("http://www.lvh.me/")
    end

    it "redirects sign-in to www" do
      get new_user_session_path
      expect(response).to redirect_to("http://www.lvh.me/users/sign_in")
    end

    it "redirects sign-up to www" do
      get new_user_registration_path
      expect(response).to redirect_to("http://www.lvh.me/users/sign_up")
    end

    it "redirects forgot-password to www" do
      get new_user_password_path
      expect(response).to redirect_to("http://www.lvh.me/users/password/new")
    end

    it "preserves the query string" do
      get "/users/sign_in", params: { foo: "bar" }
      expect(response).to redirect_to("http://www.lvh.me/users/sign_in?foo=bar")
    end

    it "redirects permanently" do
      get "/"
      expect(response).to have_http_status(:moved_permanently)
    end
  end

  describe "public pages requested on the bare apex" do
    before { host! "lvh.me" }

    it "permanently redirects the landing page to www" do
      get "/"
      expect(response).to have_http_status(:moved_permanently)
      expect(response).to redirect_to("http://www.lvh.me/")
    end

    it "permanently redirects sign-up to www" do
      get new_user_registration_path
      expect(response).to have_http_status(:moved_permanently)
      expect(response).to redirect_to("http://www.lvh.me/users/sign_up")
    end
  end

  describe "search engine indexing of the app surface" do
    let(:account) { create(:account) }
    let!(:event) { create(:event, account: account) }

    it "marks app subdomain responses noindex" do
      account.account_users.create!(user: user)
      sign_in user
      host! "app.lvh.me"
      post account_session_path, params: { account_id: account.id }
      get event_path(event)
      expect(response).to have_http_status(:ok)
      expect(response.headers["X-Robots-Tag"]).to eq("noindex, nofollow")
    end

    it "leaves www responses indexable" do
      host! "www.lvh.me"
      get "/"
      expect(response.headers["X-Robots-Tag"]).to be_nil
    end
  end

  describe "public pages requested on the www subdomain" do
    before { host! "www.lvh.me" }

    it "renders the landing page in place" do
      get "/"
      expect(response).to have_http_status(:ok)
    end

    it "renders the sign-in page in place" do
      get new_user_session_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe "signing in on www" do
    let(:account) { create(:account) }
    let!(:event) { create(:event, account: account) }

    before do
      account.account_users.create!(user: user)
      host! "www.lvh.me"
    end

    it "redirects into the app subdomain" do
      post user_session_path, params: { user: { email: user.email, password: "password123" } }
      expect(response).to redirect_to("http://app.lvh.me#{event_path(event)}")
    end
  end

  describe "signing out on app" do
    before do
      sign_in user
      host! "app.lvh.me"
    end

    it "redirects to the www landing" do
      delete destroy_user_session_path
      expect(response).to redirect_to("http://www.lvh.me/")
    end
  end

  describe "unauthenticated access to the app surface" do
    before { host! "app.lvh.me" }

    it "ends up at the www sign-in page" do
      get settings_path
      expect(response).to redirect_to(new_user_session_path)
      follow_redirect!
      expect(response).to redirect_to("http://www.lvh.me/users/sign_in")
    end
  end

  describe "single-surface host (no subdomain split)" do
    before { host! "app.example.com" }

    it "does not redirect public pages off example.com" do
      get new_user_session_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe "session cookie scoping" do
    def set_cookie_header
      Array(response.headers["Set-Cookie"]).join("\n")
    end

    it "widens the cookie to the registrable domain on lvh.me" do
      host! "www.lvh.me"
      get new_user_session_path
      expect(set_cookie_header).to match(/domain=\.lvh\.me/i)
    end

    it "keeps a host-only cookie on single-surface hosts" do
      host! "www.example.com"
      get new_user_session_path
      expect(set_cookie_header).not_to match(/domain=/i)
    end
  end

  describe "auth forms" do
    it "renders the login form as a native (non-Turbo) submission" do
      host! "www.lvh.me"
      get new_user_session_path
      expect(response.body).to include('data-turbo="false"')
    end
  end

  describe "full cross-subdomain session lifecycle" do
    let(:account) { create(:account) }
    let!(:event) { create(:event, account: account) }

    before { account.account_users.create!(user: user) }

    it "shares the session www->app and clears it on sign-out" do
      # Sign in on www -> handed off to app.
      host! "www.lvh.me"
      post user_session_path, params: { user: { email: user.email, password: "password123" } }
      expect(response).to redirect_to("http://app.lvh.me#{event_path(event)}")

      # The shared .lvh.me cookie authenticates the app subdomain (no bounce).
      host! "app.lvh.me"
      get event_path(event)
      expect(response).to have_http_status(:ok)

      # Sign out from app -> back to the www landing.
      delete destroy_user_session_path
      expect(response).to redirect_to("http://www.lvh.me/")

      # Session is actually cleared: the app surface now bounces to login.
      get event_path(event)
      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
