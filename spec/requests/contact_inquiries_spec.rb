require "rails_helper"

RSpec.describe "Contact inquiries", type: :request do
  include Devise::Test::IntegrationHelpers
  include ActiveJob::TestHelper

  before { host! "www.lvh.me" }

  let(:valid_params) do
    {
      contact_inquiry: {
        inquirer_type: "vendor",
        name: "Jane Cruz",
        email: "jane@example.com",
        phone: "+63 917 123 4567",
        company_name: "Cruz Florals",
        message: "We would love to partner with Wedclub."
      }
    }
  end

  describe "GET /contact" do
    it "renders publicly and is indexable" do
      get contact_path

      expect(response).to have_http_status(:ok)
      document = Nokogiri::HTML(response.body)
      expect(document.at_css("title").text).to eq(Views::ContactInquiries::New::TITLE)
      expect(document.at_css('meta[name="robots"]')["content"]).to eq("index,follow")
      expect(document.at_css('link[rel="canonical"]')["href"]).to eq("http://www.lvh.me/contact")
      expect(document.at_css("form##{Views::ContactInquiries::Form.dom_id}")["action"]).to eq("/contact")
    end

    it "prefills the name and email of a signed-in user" do
      user = create(:user)
      sign_in user
      get contact_path

      document = Nokogiri::HTML(response.body)
      expect(document.at_css("#contact_inquiry_name")["value"]).to eq(user.full_name)
      expect(document.at_css("#contact_inquiry_email")["value"]).to eq(user.email)
    end

    it "redirects the app subdomain to www" do
      host! "app.lvh.me"
      get contact_path
      expect(response).to redirect_to("http://www.lvh.me/contact")
    end
  end

  describe "POST /contact" do
    it "saves the inquiry and emails the Wedclub inbox" do
      expect {
        perform_enqueued_jobs { post contact_path, params: valid_params, as: :turbo_stream }
      }.to change(ContactInquiry, :count).by(1)

      contact_inquiry = ContactInquiry.last
      expect(contact_inquiry).to have_attributes(inquirer_type: "vendor", company_name: "Cruz Florals")
      expect(ActionMailer::Base.deliveries.last.to).to eq([ ContactInquiryMailer::INBOX ])
    end

    it "saves uploaded screenshots and attaches them to the email" do
      screenshot = Rack::Test::UploadedFile.new(StringIO.new("png"), "image/png", original_filename: "screenshot.png")
      params_with_attachment = valid_params.deep_merge(contact_inquiry: { attachments: [ screenshot ] })

      perform_enqueued_jobs { post contact_path, params: params_with_attachment, as: :turbo_stream }

      expect(ContactInquiry.last.attachments.map { |attachment| attachment.filename.to_s }).to eq([ "screenshot.png" ])
      expect(ActionMailer::Base.deliveries.last.attachments.map(&:filename)).to eq([ "screenshot.png" ])
    end

    it "rejects uploads that are not images" do
      document = Rack::Test::UploadedFile.new(StringIO.new("%PDF"), "application/pdf", original_filename: "notes.pdf")

      expect {
        post contact_path, params: valid_params.deep_merge(contact_inquiry: { attachments: [ document ] }), as: :turbo_stream
      }.not_to change(ContactInquiry, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("must be images")
    end

    it "replaces the form with a confirmation and toasts over turbo stream" do
      post contact_path, params: valid_params, as: :turbo_stream

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(%(target="#{Views::ContactInquiries::Form.dom_id}"), "Message sent", 'action="toast"')
    end

    it "redirects back to the contact page over html" do
      post contact_path, params: valid_params

      expect(response).to redirect_to(contact_path)
      expect(flash[:notice]).to eq("Thanks for reaching out! We'll get back to you soon.")
    end

    it "re-renders the form with errors when invalid" do
      invalid_params = valid_params.deep_merge(contact_inquiry: { email: "", message: "" })

      expect {
        post contact_path, params: invalid_params, as: :turbo_stream
      }.not_to change(ContactInquiry, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("can&#39;t be blank", 'action="toast"')
    end

    it "renders the page with errors over html when invalid" do
      post contact_path, params: valid_params.deep_merge(contact_inquiry: { message: "" })

      expect(response).to have_http_status(:unprocessable_content)
      expect(Nokogiri::HTML(response.body).at_css("title").text).to eq(Views::ContactInquiries::New::TITLE)
    end

    it "asks for an inquirer type again instead of defaulting when it is not allowed" do
      post contact_path, params: valid_params.deep_merge(contact_inquiry: { inquirer_type: "admin" })

      expect(response).to have_http_status(:unprocessable_content)
      document = Nokogiri::HTML(response.body)
      expect(document.at_css('input[name="contact_inquiry[inquirer_type]"]')["value"]).to be_blank
      expect(document.at_css('[data-ruby-ui--select-target="value"]').text).to eq("Select one")
    end

    it "silently drops submissions that fill the honeypot" do
      spam_params = valid_params.deep_merge(contact_inquiry: { referral_code: "SPAM123" })

      expect {
        post contact_path, params: spam_params, as: :turbo_stream
      }.not_to change(ContactInquiry, :count)

      expect(response).to have_http_status(:ok)
      expect(enqueued_jobs).to be_empty
    end
  end

  it "links the contact page from the landing page header and footer" do
    get root_path

    document = Nokogiri::HTML(response.body)
    expect(document.css('header a[href="/contact"]')).to be_present
    expect(document.css('footer a[href="/contact"]')).to be_present
  end
end
