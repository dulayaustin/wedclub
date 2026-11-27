module Notifications
  class MonthlyEventReminderJob < ApplicationJob
    queue_as :default

    def perform
      upcoming_events_by_user.each do |user, events|
        next unless user.confirmed?

        email_subscription = EmailSubscription.for(user: user, category: :monthly_reminder)
        next unless remindable?(email_subscription)

        EmailSubscription.transaction do
          EventReminderMailer.with(user: user, events: events, email_subscription: email_subscription).monthly.deliver_later
          email_subscription.record_sent!
        end
      end
    end

    private

    def upcoming_events_by_user
      events_by_user = Hash.new { |hash, user| hash[user] = [] }

      upcoming_events.group_by(&:account).each do |account, events|
        memberships = account.full_access_memberships
        events.each do |event|
          event.notifiable_users(memberships: memberships).each { |user| events_by_user[user] << event }
        end
      end

      events_by_user
    end

    def upcoming_events
      Event.where(event_date: Time.current..).includes(:account, :event_members).order(:event_date)
    end

    def remindable?(email_subscription)
      email_subscription.subscribed? && !email_subscription.sent_since?(Time.current.beginning_of_month)
    end
  end
end
