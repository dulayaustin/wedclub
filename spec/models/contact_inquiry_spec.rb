require "rails_helper"

RSpec.describe ContactInquiry, type: :model do
  subject(:contact_inquiry) { build(:contact_inquiry) }

  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_presence_of(:email) }
  it { is_expected.to validate_presence_of(:message) }
  it { is_expected.to validate_length_of(:message).is_at_most(ContactInquiry::MAXIMUM_MESSAGE_LENGTH) }

  it "rejects a malformed email" do
    contact_inquiry.email = "not-an-email"
    expect(contact_inquiry).not_to be_valid
    expect(contact_inquiry.errors[:email]).to be_present
  end

  it "rejects an unknown inquirer type" do
    contact_inquiry.inquirer_type = "admin"
    expect(contact_inquiry).not_to be_valid
    expect(contact_inquiry.errors[:inquirer_type]).to be_present
  end

  it "normalizes the email and blanks optional fields" do
    contact_inquiry.email = "  Jane@Example.COM "
    contact_inquiry.company_name = "   "
    expect(contact_inquiry.email).to eq("jane@example.com")
    expect(contact_inquiry.company_name).to be_nil
  end

  it "labels every inquirer type" do
    expect(ContactInquiry::INQUIRER_TYPE_LABELS.keys).to match_array(described_class.inquirer_types.keys)
  end

  it "is spam when the honeypot is filled" do
    contact_inquiry.referral_code = "SPAM123"
    expect(contact_inquiry).to be_spam
  end

  it "collapses line breaks in single-line fields" do
    contact_inquiry.name = "Jane\r\nBcc: someone@example.com"
    contact_inquiry.company_name = "Cruz\nFlorals"
    expect(contact_inquiry.name).to eq("Jane Bcc: someone@example.com")
    expect(contact_inquiry.company_name).to eq("Cruz Florals")
  end

  describe "attachments" do
    def attach_image(filename: "screenshot.png", content_type: "image/png", bytes: "png")
      contact_inquiry.attachments.attach(io: StringIO.new(bytes), filename: filename, content_type: content_type)
    end

    it "accepts screenshots and photos" do
      attach_image
      attach_image(filename: "photo.jpg", content_type: "image/jpeg")
      expect(contact_inquiry).to be_valid
    end

    it "rejects files that are not images" do
      attach_image(filename: "notes.pdf", content_type: "application/pdf", bytes: "%PDF")
      expect(contact_inquiry).not_to be_valid
      expect(contact_inquiry.errors[:attachments]).to include("must be images (JPG, PNG, GIF, WebP or HEIC)")
    end

    it "rejects more than the maximum number of images" do
      (ContactInquiry::MAXIMUM_ATTACHMENTS + 1).times { |index| attach_image(filename: "screenshot-#{index}.png") }
      expect(contact_inquiry).not_to be_valid
      expect(contact_inquiry.errors[:attachments]).to include("can include at most #{ContactInquiry::MAXIMUM_ATTACHMENTS} images")
    end

    it "rejects images over the size limit" do
      attach_image(bytes: "x" * (ContactInquiry::MAXIMUM_ATTACHMENT_BYTE_SIZE + 1))
      expect(contact_inquiry).not_to be_valid
      expect(contact_inquiry.errors[:attachments]).to include("must each be smaller than 5MB")
    end
  end
end
