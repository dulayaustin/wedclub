require "rails_helper"

RSpec.describe ContactInquiryMailer, type: :mailer do
  describe "#received" do
    let(:contact_inquiry) { create(:contact_inquiry, :vendor, name: "Jane Cruz", email: "jane@example.com", message: "We would love to partner with you.") }
    let(:mail) { described_class.with(contact_inquiry: contact_inquiry).received }

    it "sends to the Wedclub inbox with the inquirer as reply-to" do
      expect(mail.to).to eq([ ContactInquiryMailer::INBOX ])
      expect(mail.reply_to).to eq([ "jane@example.com" ])
      expect(mail.subject).to eq("New contact inquiry from Jane Cruz (Wedding supplier or venue)")
    end

    it "includes the inquiry details" do
      expect(mail.text_part.body.decoded).to include(
        "jane@example.com", contact_inquiry.company_name, "+63 917 123 4567", "We would love to partner with you."
      )
    end

    it "attaches the uploaded images" do
      contact_inquiry.attachments.attach(io: StringIO.new("png"), filename: "screenshot.png", content_type: "image/png")

      expect(mail.attachments.map(&:filename)).to eq([ "screenshot.png" ])
      expect(mail.text_part.body.decoded).to include("Attachments: 1 image(s) attached to this email.")
    end
  end
end
