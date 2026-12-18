# frozen_string_literal: true

module PlusOneHosting
  extend ActiveSupport::Concern

  included do
    belongs_to :plus_one_of, class_name: "Guest", optional: true, inverse_of: :plus_one
    has_one :plus_one, class_name: "Guest", foreign_key: :plus_one_of_id, inverse_of: :plus_one_of,
                       dependent: :destroy, autosave: true

    scope :invited, -> { where(plus_one_of_id: nil) }
    scope :plus_ones, -> { where.not(plus_one_of_id: nil) }

    delegate :first_name, :last_name, to: :plus_one, prefix: true, allow_nil: true

    before_validation :prepare_plus_one, unless: :plus_one_of_id?
    validate :attends_only_with_guest, if: :plus_one_of
    after_save :forget_removed_plus_one
  end

  def plus_one_first_name=(name)
    assign_plus_one_name(:first_name, name)
  end

  def plus_one_last_name=(name)
    assign_plus_one_name(:last_name, name)
  end

  def plus_one_rsvp_status=(status)
    @plus_one_rsvp_status = status.presence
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
    return unless plus_one
    return plus_one.mark_for_destruction if !allow_plus_one? || plus_one_full_name.blank?

    plus_one.event = event
    plus_one.rsvp_status = @plus_one_rsvp_status || plus_one_rsvp_status_following_guest
  end

  def plus_one_rsvp_status_following_guest
    return rsvp_status if plus_one.new_record? || !rsvp_attending? || plus_one.rsvp_no_reply?

    plus_one.rsvp_status
  end

  def attends_only_with_guest
    errors.add(:rsvp_status, "can't be attending without their guest") if rsvp_attending? && !plus_one_of.rsvp_attending?
  end

  def forget_removed_plus_one
    @plus_one_rsvp_status = nil
    association(:plus_one).reset if plus_one&.destroyed?
  end
end
