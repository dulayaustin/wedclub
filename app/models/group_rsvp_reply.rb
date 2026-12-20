# frozen_string_literal: true

class GroupRsvpReply
  include ActiveModel::Model

  NO_ANSWER_MESSAGE = "Please answer for at least one guest"

  attr_reader :leader, :member_replies, :saved_replies

  def self.offered_to?(guest) = guest.group_leader? && guest.guest_group.members.rsvp_no_reply.exists?

  def initialize(leader:, email: nil, member_answers: [])
    @leader = leader
    @email = email
    @member_answers = member_answers.to_h { |answer| [ answer[:guest_id].to_i, answer.except(:guest_id) ] }
    @member_replies = pending_members.map { |member| build_member_reply(member) }
    @saved_replies = []
  end

  def guest_group = leader.guest_group

  def replied_members = members.reject(&:rsvp_no_reply?)

  def reserved_seats = members.sum(&:reserved_seats)

  def reserved_seats_label = "#{reserved_seats} #{"seat".pluralize(reserved_seats)}"

  def leader_reply = member_replies.find { |reply| reply.guest == leader }

  def email = leader_reply&.email || @email

  def collects_contact_details? = leader_reply.present? && leader_reply.collects_contact_details?

  def valid?
    errors.clear
    errors.add(:base, :no_answer, message: NO_ANSWER_MESSAGE) if answered_replies.empty?
    answered_replies.map(&:valid?).all? && errors.empty?
  end

  def save
    return false unless valid?

    Guest.transaction do
      @saved_replies = answered_replies.select(&:save)
    end
    @saved_replies.any? || already_replied!
  end

  def already_replied? = errors.of_kind?(:base, :already_replied)

  private

  def members
    @members ||= guest_group.members.includes(:plus_one).order(:first_name, :last_name, :id)
                            .to_a.sort_by { |member| member == leader ? 0 : 1 }
  end

  def pending_members = members.select(&:rsvp_no_reply?)

  def answered_replies = member_replies.select { |reply| reply.rsvp_status.present? }

  def build_member_reply(member)
    answer = @member_answers.fetch(member.id, {})
    answer = answer.merge(email: @email) if member == leader
    RsvpReply.new(guest: member, **answer.slice(:rsvp_status, :email, :plus_one_answer, :plus_one_first_name, :plus_one_last_name))
  end

  def already_replied!
    errors.add(:base, :already_replied, message: RsvpReply::ALREADY_REPLIED_MESSAGE)
    false
  end
end
