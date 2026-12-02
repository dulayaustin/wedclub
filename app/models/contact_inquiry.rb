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

  enum :inquirer_type, { couple: 0, vendor: 1, planner: 2, other: 3 }, validate: true

  attribute :referral_code, :string

  normalizes :name, :company_name, :phone, with: ->(value) { value.squish.presence }
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :name, presence: true, length: { maximum: 120 }
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :phone, length: { maximum: 40 }
  validates :company_name, length: { maximum: 160 }
  validates :message, presence: true, length: { maximum: MAXIMUM_MESSAGE_LENGTH }

  def inquirer_type_label
    INQUIRER_TYPE_LABELS.fetch(inquirer_type)
  end

  def spam?
    referral_code.present?
  end
end
