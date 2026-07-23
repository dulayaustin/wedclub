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
          phone: "+63 917 123 4567"
        },
        event: {
          title: "Smith & Jones Wedding",
          event_date: 1.year.from_now.to_date.to_s
        },
        account_user: {
          role: "coordinator"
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

      it "redirects to the new event page" do
        post user_registration_path, params: valid_params
        event = Event.last
        expect(response).to redirect_to(event_path(event))
      end

      it "persists the user's phone number" do
        post user_registration_path, params: valid_params
        expect(User.last.phone).to eq("+63 917 123 4567")
      end

      it "stores a blank phone as null" do
        post user_registration_path, params: valid_params.deep_merge(user: { phone: "" })
        expect(User.last.phone).to be_nil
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
