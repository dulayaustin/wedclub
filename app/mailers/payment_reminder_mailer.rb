class PaymentReminderMailer < ApplicationMailer
  DIGEST_KIND_ORDER      = %w[payment_overdue payment_due_today payment_due_soon].freeze
  MISSING_REFERENCE_DATE = Date.new(9999, 12, 31)

  def due_digest
    @user, @account = params.values_at(:user, :account)
    @notifications  = most_urgent_first(params[:notifications])
    @includes_overdue = @notifications.any?(&:kind_payment_overdue?)

    @account.in_zone do
      mail(to: @user.email, subject: subject_line)
    end
  end

  private

  def most_urgent_first(notifications)
    notifications.sort_by do |notification|
      [ DIGEST_KIND_ORDER.index(notification.kind) || DIGEST_KIND_ORDER.size,
        notification.reference_date || MISSING_REFERENCE_DATE ]
    end
  end

  def subject_line
    return "Overdue payments for #{@account.name}" if @includes_overdue

    "Upcoming payments for #{@account.name}"
  end
end
