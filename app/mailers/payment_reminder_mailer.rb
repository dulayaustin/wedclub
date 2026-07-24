class PaymentReminderMailer < ApplicationMailer
  def due_digest
    @user, @account, @notifications = params.values_at(:user, :account, :notifications)

    @account.in_zone do
      mail(to: @user.email, subject: "Upcoming payments for #{@account.name}")
    end
  end
end
