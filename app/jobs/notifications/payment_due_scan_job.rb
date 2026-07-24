module Notifications
  # Daily sweep turning payment-term milestones into Notification rows and a
  # per-user digest email. Scheduled from config/recurring.yml.
  #
  # Idempotent: the unique index on (account, subject, kind) means a milestone
  # fires once, and only rows created by this run are emailed — so re-running
  # never resends the digest.
  class PaymentDueScanJob < ApplicationJob
    include CurrencyFormatting
    include DatetimeFormatting
    include ActionView::Helpers::NumberHelper

    KIND_TITLES = {
      payment_due_soon:  "Upcoming payment",
      payment_due_today: "Payment due today",
      payment_overdue:   "Overdue payment"
    }.freeze

    queue_as :default

    def perform
      Account.find_each { |account| process_account(account) }
    end

    private

    def process_account(account)
      account.in_zone do
        hits = PaymentTerms::DueScan.new(account: account).call.hits
        return if hits.empty?

        users = account.users.to_a
        delivered = Hash.new { |hash, user| hash[user] = [] }

        hits.each do |hit|
          activity = create_activity(account, hit)
          next if activity.nil?

          activity.notify!(users).each { |notification| delivered[notification.user] << notification }
        end

        delivered.each do |user, notifications|
          PaymentReminderMailer
            .with(user: user, account: account, notifications: notifications)
            .due_digest
            .deliver_later
        end
      end
    end

    def create_activity(account, hit)
      term    = hit.payment_term
      payable = term.payable

      Activity.create!(
        account:        account,
        actor:          nil, # time-driven, no actor
        subject:        term,
        kind:           hit.kind,
        title:          "#{KIND_TITLES.fetch(hit.kind)}: #{payable.name}",
        body:           body_for(term, hit, account),
        url:            path_for(payable),
        reference_date: hit.due_date
      )
    rescue ActiveRecord::RecordNotUnique
      nil # already fired for this term on an earlier run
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
