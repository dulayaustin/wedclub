class EmailSubscriptionsController < ApplicationController
  before_action :set_email_subscription

  def update
    if @email_subscription.update(email_subscription_params)
      respond_with_updated(@email_subscription)
    else
      respond_with_update_error(@email_subscription, alert: "Could not update email preferences.")
    end
  end

  private

  def set_email_subscription
    if EmailSubscription.categories.key?(params[:category])
      @email_subscription = EmailSubscription.for(user: current_user, category: params[:category])
      return
    end

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to app_home, alert: "Email preference not found." }
    end
  end

  def respond_with_updated(email_subscription)
    notice = if email_subscription.subscribed?
      "You'll receive #{email_subscription.category_name.downcase}."
    else
      "You won't receive #{email_subscription.category_name.downcase}."
    end

    respond_to do |format|
      format.turbo_stream { render turbo_stream: [ row_stream(email_subscription), toast_stream(notice) ] }
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_update_error(email_subscription, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ row_stream(email_subscription.reload), toast_stream(alert, variant: :error) ], status: :unprocessable_content
      end
      format.html { redirect_to app_home, alert: alert }
    end
  end

  def row_stream(email_subscription)
    replace_view(
      Views::Settings::EmailPreferenceRow.dom_id(email_subscription),
      Views::Settings::EmailPreferenceRow.new(email_subscription: email_subscription)
    )
  end

  def email_subscription_params
    params.expect(email_subscription: [ :subscribed ])
  end
end
