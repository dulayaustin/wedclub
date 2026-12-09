require "rails_helper"

RSpec.describe "Registrations", type: :system do
  describe "GET /users/sign_up" do
    before { visit new_user_registration_path }

    it "loads the sign-up page" do
      expect(page).to have_css("h1", text: "Create your account")
    end

    it "has Your Profile and Your Event subheadings" do
      expect(page).to have_css("h2", text: "Your Profile")
      expect(page).to have_css("h2", text: "Your Event")
    end

    it "has all profile fields" do
      expect(page).to have_field("user_first_name")
      expect(page).to have_field("user_last_name")
      expect(page).to have_field("user_email")
      expect(page).to have_field("user_phone")
      expect(page).to have_field("user_password")
      expect(page).to have_field("user_password_confirmation")
    end

    it "has bride, groom and coordinator role radio buttons" do
      expect(page).to have_css("input[type='radio'][value='bride']")
      expect(page).to have_css("input[type='radio'][value='groom']")
      expect(page).to have_css("input[type='radio'][value='coordinator']")
    end

    it "has event fields" do
      expect(page).to have_field("event_title")
      expect(page).to have_field("event_event_date")
    end

    it "has a Sign Up button" do
      expect(page).to have_button("Sign Up")
    end

    it "has a Sign In link" do
      expect(page).to have_link("Sign In", href: new_user_session_path)
    end

    it "reveals and re-masks the password via the show password toggle", :js do
      toggle = find("#user_password").sibling("button")

      expect(page).to have_css("#user_password[type='password']")

      toggle.click
      expect(page).to have_css("#user_password[type='text']")

      toggle.click
      expect(page).to have_css("#user_password[type='password']")
    end

    context "as a coordinator" do
      it "disables the coordinator role while it is under development", :js do
        expect(page).to have_field("account_user_role_coordinator", type: "radio", disabled: true)
        find("[data-slot='tooltip-trigger']", text: "Coordinator").hover
        expect(page).to have_css("[data-slot='tooltip-content']", text: Views::Users::Registrations::New::UNAVAILABLE_ROLE_MESSAGE)
      end
    end

    context "with valid data" do
      it "creates an unconfirmed user and directs them to confirm their email" do
        fill_in "user_first_name", with: "Jane"
        fill_in "user_last_name", with: "Doe"
        fill_in "user_email", with: "jane.doe@example.com"
        fill_in "user_password", with: "password123"
        fill_in "user_password_confirmation", with: "password123"
        choose "Bride"
        fill_in "event_title", with: "Doe & Smith Wedding"
        check "user_terms_accepted"
        click_button "Sign Up"

        expect(page).to have_current_path(new_user_session_path)
        expect(page).to have_text(/confirm your email/i)
        expect(User.find_by(email: "jane.doe@example.com")).not_to be_confirmed
      end
    end
  end
end
