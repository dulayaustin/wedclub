# == Schema Information
#
# Table name: contact_inquiries
#
#  id            :bigint           not null, primary key
#  company_name  :string
#  email         :string           not null
#  inquirer_type :integer          not null
#  message       :text             not null
#  name          :string           not null
#  phone         :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_contact_inquiries_on_created_at  (created_at)
#
class ContactInquiry < ApplicationRecord
  INQUIRER_TYPE_LABELS = {
    "couple"  => "Couple planning a wedding",
    "vendor"  => "Wedding supplier or venue",
    "planner" => "Wedding planner or coordinator",
    "other"   => "Something else"
  }.freeze

  MAXIMUM_MESSAGE_LENGTH = 5000
  MAXIMUM_ATTACHMENTS = 3
  MAXIMUM_ATTACHMENT_BYTE_SIZE = 5.megabytes
  ALLOWED_ATTACHMENT_CONTENT_TYPES = %w[image/jpeg image/png image/gif image/webp image/heic image/heif].freeze

  enum :inquirer_type, { couple: 0, vendor: 1, planner: 2, other: 3 }, validate: true

  has_many_attached :attachments

  attribute :referral_code, :string

  normalizes :name, :company_name, :phone, with: ->(value) { value.squish.presence }
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :name, presence: true, length: { maximum: 120 }
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :phone, length: { maximum: 40 }
  validates :company_name, length: { maximum: 160 }
  validates :message, presence: true, length: { maximum: MAXIMUM_MESSAGE_LENGTH }
  validate  :attachments_count
  validate  :attachments_content_type
  validate  :attachments_byte_size

  def inquirer_type_label
    INQUIRER_TYPE_LABELS.fetch(inquirer_type)
  end

  def spam?
    referral_code.present?
  end

  private

  def attachments_count
    return if attachments.size <= MAXIMUM_ATTACHMENTS

    errors.add(:attachments, "can include at most #{MAXIMUM_ATTACHMENTS} images")
  end

  def attachments_content_type
    return if attachments.all? { |attachment| ALLOWED_ATTACHMENT_CONTENT_TYPES.include?(attachment.content_type) }

    errors.add(:attachments, "must be images (JPG, PNG, GIF, WebP or HEIC)")
  end

  def attachments_byte_size
    return if attachments.all? { |attachment| attachment.byte_size <= MAXIMUM_ATTACHMENT_BYTE_SIZE }

    errors.add(:attachments, "must each be smaller than #{MAXIMUM_ATTACHMENT_BYTE_SIZE / 1.megabyte}MB")
  end
end
