require 'rails_helper'

RSpec.describe "Users::Registrations", type: :request do
  describe "GET /users/sign_up" do
    it "returns http success" do
      get new_user_registration_path
      expect(response).to have_http_status(:success)
    end
  end

  describe "POST /users" do
    let(:valid_params) do
      {
        user: {
          first_name: "Jane",
          last_name: "Smith",
          email: "jane@example.com",
          password: "password123",
          password_confirmation: "password123",
          phone: "+63 917 123 4567",
          terms_accepted: "1"
        },
        event: {
          title: "Smith & Jones Wedding",
          event_date: 1.year.from_now.to_date.to_s
        },
        account_user: {
          role: "bride"
        }
      }
    end

    context "with valid params" do
      it "creates user, account, and event" do
        expect {
          post user_registration_path, params: valid_params
        }.to change(User, :count).by(1)
          .and change(Account, :count).by(1)
          .and change(Event, :count).by(1)
      end

      it "redirects to the sign-in page with a confirmation notice" do
        post user_registration_path, params: valid_params
        expect(response).to redirect_to(new_user_session_path)
        expect(flash[:notice]).to match(/confirm your email/i)
      end

      it "does not sign the user in before confirmation" do
        post user_registration_path, params: valid_params
        expect(controller.current_user).to be_nil
      end

      it "leaves the new user unconfirmed" do
        post user_registration_path, params: valid_params
        expect(User.last).not_to be_confirmed
      end

      it "sends confirmation instructions" do
        expect {
          post user_registration_path, params: valid_params
        }.to have_enqueued_mail(Devise::Mailer, :confirmation_instructions)
      end

      it "persists the user's phone number" do
        post user_registration_path, params: valid_params
        expect(User.last.phone).to eq("+63 917 123 4567")
      end

      it "stores a blank phone as null" do
        post user_registration_path, params: valid_params.deep_merge(user: { phone: "" })
        expect(User.last.phone).to be_nil
      end

      it "records when the user accepted the terms and privacy policy" do
        post user_registration_path, params: valid_params
        expect(User.last.terms_accepted_at).to be_within(1.minute).of(Time.current)
      end
    end

    context "as a bride or groom" do
      it "creates a couple account named after the event" do
        post user_registration_path, params: valid_params

        account = Account.last
        expect(account).to be_couple
        expect(account.name).to eq("Smith & Jones Wedding")
        expect(account.account_users.sole).to have_attributes(role: "bride", owner: true)
      end
    end

    context "as a coordinator" do
      let(:coordinator_params) do
        valid_params.deep_merge(account_user: { role: "coordinator" }, account: { name: "Bloom & Vow Weddings" })
      end

      it "creates a business account named after the business, owned by the coordinator" do
        expect { post user_registration_path, params: coordinator_params }.to change(Account, :count).by(1)

        account = Account.last
        expect(account).to be_business
        expect(account.name).to eq("Bloom & Vow Weddings")
        expect(account.account_users.sole).to have_attributes(role: "coordinator", owner: true)
      end

      it "does not create an event, even if event fields are sent" do
        expect {
          post user_registration_path, params: coordinator_params
        }.to change(Account, :count).by(1).and change(Event, :count).by(0)

        expect(response).to redirect_to(new_user_session_path)
      end

      it "signs up without any event fields" do
        expect {
          post user_registration_path, params: coordinator_params.except(:event)
        }.to change(Account, :count).by(1)
      end

      it "requires a business name" do
        expect {
          post user_registration_path, params: coordinator_params.deep_merge(account: { name: "" })
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include(ERB::Util.html_escape("can't be blank"))
      end
    end

    context "without accepting the terms" do
      it "rejects the sign-up without creating any records" do
        expect {
          post user_registration_path, params: valid_params.deep_merge(user: { terms_accepted: "0" })
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("must be accepted to create an account")
      end
    end

    context "with invalid user params" do
      it "returns unprocessable_content" do
        post user_registration_path, params: valid_params.deep_merge(user: { email: "" })
        expect(response).to have_http_status(:unprocessable_content)
      end

      it "does not create any records" do
        expect { post user_registration_path, params: valid_params.deep_merge(user: { email: "" }) }.not_to change(User, :count)
        expect { post user_registration_path, params: valid_params.deep_merge(user: { email: "" }) }.not_to change(Account, :count)
        expect { post user_registration_path, params: valid_params.deep_merge(user: { email: "" }) }.not_to change(Event, :count)
      end
    end

    context "with invalid event params" do
      it "returns unprocessable_content" do
        post user_registration_path, params: valid_params.deep_merge(event: { title: "" })
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end
end
