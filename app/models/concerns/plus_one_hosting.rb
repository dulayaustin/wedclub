# frozen_string_literal: true

module PlusOneHosting
  extend ActiveSupport::Concern

  included do
    belongs_to :plus_one_of, class_name: "Guest", optional: true, inverse_of: :plus_one
    has_one :plus_one, class_name: "Guest", foreign_key: :plus_one_of_id, inverse_of: :plus_one_of,
                       dependent: :destroy, autosave: true

    enum :plus_one_rsvp_status, { no_reply: 0, attending: 1, declined: 2 }, prefix: :plus_one

    scope :invited, -> { where(plus_one_of_id: nil) }
    scope :plus_ones, -> { where.not(plus_one_of_id: nil) }

    delegate :first_name, :last_name, to: :plus_one, prefix: true, allow_nil: true

    before_validation :prepare_plus_one, unless: :plus_one_of_id?
    after_save :forget_removed_plus_one
  end

  def plus_one_first_name=(name)
    assign_plus_one_name(:first_name, name)
  end

  def plus_one_last_name=(name)
    assign_plus_one_name(:last_name, name)
  end

  def plus_one_full_name = plus_one&.full_name.to_s.squish

  private

  def assign_plus_one_name(attribute, name)
    name = name.to_s.squish.presence
    return if plus_one.nil? && name.nil?

    build_plus_one unless plus_one
    plus_one.public_send(:"#{attribute}=", name)
  end

  def prepare_plus_one
    allow_plus_one? && plus_one_full_name.present? ? confirm_plus_one : drop_plus_one
  end

  def drop_plus_one
    plus_one&.mark_for_destruction
    self.plus_one_rsvp_status = :no_reply if plus_one_attending?
  end

  def confirm_plus_one
    self.plus_one_rsvp_status = :attending if rsvp_attending? && plus_one_no_reply?
    plus_one.event = event
    plus_one.rsvp_status = rsvp_attending? ? plus_one_rsvp_status : rsvp_status
  end

  def forget_removed_plus_one
    association(:plus_one).reset if plus_one&.destroyed?
  end
end
