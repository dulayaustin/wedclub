module Notifications
  # Daily sweep turning payment-term milestones into Notification rows and a
  # per-user digest email. Scheduled from config/recurring.yml.
  #
  # Idempotent: the unique index on (account, subject, kind) means a milestone
  # fires once, and a notification is stamped `emailed_at` once it has been sent
  # — so re-running never resends the digest.
  #
  # An overdue milestone reaches the bell the day after its due date, but is held
  # back from the digest until OVERDUE_EMAIL_GRACE_DAYS have passed.
  class PaymentDueScanJob < ApplicationJob
    include CurrencyFormatting
    include DatetimeFormatting
    include ActionView::Helpers::NumberHelper

    KIND_TITLES = {
      payment_due_soon:  "Upcoming payment",
      payment_due_today: "Payment due today",
      payment_overdue:   "Overdue payment"
    }.freeze

    OVERDUE_EMAIL_GRACE_DAYS = 7

    queue_as :default

    def perform
      Account.find_each { |account| process_account(account) }
    end

    private

    def process_account(account)
      account.in_zone do
        record_milestones(account)
        deliver_digests(account)
      end
    end

    def record_milestones(account)
      hits = PaymentTerms::DueScan.new(account: account).call.hits
      return if hits.empty?

      memberships = account.full_access_memberships
      users_by_event = {}

      hits.each do |hit|
        activity = create_activity(account, hit)
        next if activity.nil?

        event = hit.payment_term.payable.event
        activity.notify!(users_by_event[event.id] ||= event.notifiable_users(memberships: memberships))
      end
    end

    def deliver_digests(account)
      notifications = mailable_notifications(account)
      return if notifications.empty?

      notifications.group_by(&:user).each do |user, user_notifications|
        PaymentReminderMailer
          .with(user: user, account: account, notifications: user_notifications)
          .due_digest
          .deliver_later
      end

      Notification.where(id: notifications.map(&:id)).update_all(emailed_at: Time.current)
    end

    def mailable_notifications(account)
      account.notifications
             .pending_email
             .joins(:activity)
             .merge(Activity.payment_milestones)
             .includes(:user, activity: { subject: :remittances })
             .select { |notification| ready_to_email?(notification) }
    end

    def ready_to_email?(notification)
      return false if notification.subject.payment_status == :paid
      return true unless notification.kind_payment_overdue?

      notification.reference_date.present? &&
        notification.reference_date <= Time.zone.today - OVERDUE_EMAIL_GRACE_DAYS
    end

    def create_activity(account, hit)
      term    = hit.payment_term
      payable = term.payable

      Activity.create!(
        account:        account,
        actor:          nil, # time-driven, no actor
        subject:        term,
        kind:           hit.kind,
        title:          title_for(payable, hit),
        body:           body_for(term, hit, account),
        url:            path_for(payable),
        reference_date: hit.due_date
      )
    rescue ActiveRecord::RecordNotUnique
      nil # already fired for this term on an earlier run
    end

    def title_for(payable, hit)
      "#{KIND_TITLES.fetch(hit.kind)}: #{payable.name} (#{payable.event.title})"
    end

    def body_for(term, hit, account)
      parts = []
      parts << term.description if term.description.present?

      amount = term.remaining_amount || term.absolute_amount
      parts << format_currency(amount, currency: account.currency) if amount.present?

      parts << "due #{format_event_date(hit.due_date, zone: account.time_zone)}"
      parts.join(" — ")
    end

    def path_for(payable)
      routes = Rails.application.routes.url_helpers

      case payable
      when EventSupplier then routes.event_supplier_path(payable)
      when EventVenue    then routes.event_venue_path(payable)
      end
    end
  end
end
