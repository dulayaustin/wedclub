class EventReminderMailer < ApplicationMailer
  helper DatetimeFormatting

  def monthly
    @user   = params[:user]
    @events = params[:events]
    @unsubscribe_url = email_unsubscribe_url(token: params[:email_subscription].unsubscribe_token)

    headers["List-Unsubscribe"]      = "<#{@unsubscribe_url}>"
    headers["List-Unsubscribe-Post"] = "List-Unsubscribe=One-Click"

    mail(to: @user.email, subject: subject_line)
  end

  private

  def subject_line
    return "#{@events.size} events coming up on #{Wedclub::APP_NAME}" if @events.size > 1

    event = @events.first
    days_remaining = event.days_until_event

    return "#{event.title} is today!" if days_remaining.zero?

    "#{days_remaining} #{"day".pluralize(days_remaining)} until #{event.title}"
  end
end
