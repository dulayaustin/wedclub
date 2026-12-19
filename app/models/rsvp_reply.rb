# frozen_string_literal: true

class RsvpReply
  include ActiveModel::Model
  include ActiveModel::Attributes
  include ActiveModel::Attributes::Normalization

  ANSWERS = %w[attending declined].freeze
  MAXIMUM_NAME_LENGTH = 100
  ALREADY_REPLIED_MESSAGE = "We already have this guest's reply."

  attr_accessor :guest

  attribute :rsvp_status, :string
  attribute :email, :string
  attribute :plus_one_answer, :string
  attribute :plus_one_first_name, :string
  attribute :plus_one_last_name, :string

  normalizes :email, with: ->(email) { email.strip.downcase.presence }
  normalizes :plus_one_first_name, :plus_one_last_name, with: ->(value) { value.squish.presence }

  validates :rsvp_status, inclusion: { in: ANSWERS, message: "Please choose an answer" }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_nil: true, if: :contact_details_requested?
  validates :plus_one_answer, inclusion: { in: ANSWERS, message: "Please choose an answer" }, if: :plus_one_offered?
  validates :plus_one_first_name, :plus_one_last_name,
            presence: true, length: { maximum: MAXIMUM_NAME_LENGTH }, if: :bringing_plus_one?

  def attending? = rsvp_status == "attending"

  def bringing_plus_one? = plus_one_offered? && plus_one_answer == "attending"

  def collects_contact_details?
    rsvp_page = guest.event.rsvp_page
    rsvp_page.nil? || rsvp_page.collects_contact_details?
  end

  def save
    valid? && guest.with_lock { not_replied_yet? && guest.update(guest_attributes) }
  end

  def already_replied? = errors.of_kind?(:base, :already_replied)

  private

  def not_replied_yet?
    return true unless guest.replied?

    errors.add(:base, :already_replied, message: ALREADY_REPLIED_MESSAGE)
    false
  end

  def plus_one_offered? = attending? && guest.allow_plus_one?

  def contact_details_requested? = attending? && collects_contact_details?

  def guest_attributes
    { rsvp_status: rsvp_status, **contact_attributes, **plus_one_attributes }
  end

  def contact_attributes
    contact_details_requested? ? { email: email }.compact : {}
  end

  def plus_one_attributes
    return {} unless guest.allow_plus_one?
    return declined_plus_one_attributes unless bringing_plus_one?

    {
      plus_one_first_name: plus_one_first_name,
      plus_one_last_name: plus_one_last_name,
      plus_one_rsvp_status: "attending"
    }
  end

  def declined_plus_one_attributes
    guest.plus_one ? { plus_one_rsvp_status: "declined" } : {}
  end
end
