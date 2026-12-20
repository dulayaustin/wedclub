# frozen_string_literal: true

class Views::Rsvps::GroupSent < Views::Base
  def initialize(reply:)
    @reply = reply
  end

  def view_template
    div(class: "flex flex-col items-center gap-3 py-6 text-center") do
      div(class: "flex h-12 w-12 items-center justify-center rounded-full bg-primary/10 text-primary") do
        heroicon "check", variant: :outline, options: { class: "size-6" }
      end
      Heading(level: 2, class: "text-xl font-semibold break-words") { "Thank you, #{@reply.leader.first_name}!" }
      Text(class: "text-muted-foreground") { "We received the RSVP for #{saved_guest_names}." }
      if pending_count.positive?
        Text(class: "text-sm text-muted-foreground") do
          "#{pending_count} #{"guest".pluralize(pending_count)} can still reply on their own, or you can open your RSVP link again to answer for them."
        end
      end
      Text(class: "text-sm text-muted-foreground") { "Plans changed? Please let the couple know directly." }
    end
  end

  private

  def saved_guest_names = @reply.saved_replies.map { |member_reply| member_reply.guest.full_name }.to_sentence

  def pending_count = @reply.member_replies.size - @reply.saved_replies.size
end
