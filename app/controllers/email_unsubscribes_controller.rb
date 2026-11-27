class EmailUnsubscribesController < ApplicationController
  skip_before_action :authenticate_user!
  skip_around_action :use_event_time_zone
  skip_forgery_protection only: :create

  before_action :set_email_subscription

  def show
    render Views::EmailUnsubscribes::Show.new(email_subscription: @email_subscription, token: params[:token])
  end

  def create
    @email_subscription.unsubscribe!
    respond_with_updated(notice: "You've been unsubscribed from #{@email_subscription.category_name.downcase}.")
  end

  def destroy
    @email_subscription.resubscribe!
    respond_with_updated(notice: "You're subscribed to #{@email_subscription.category_name.downcase} again.")
  end

  private

  def set_email_subscription
    @email_subscription = EmailSubscription.find_by_token_for(:unsubscribe, params[:token])
    return if @email_subscription

    render Views::EmailUnsubscribes::Show.new(email_subscription: nil, token: params[:token]), status: :not_found
  end

  def respond_with_updated(notice:)
    redirect_to email_unsubscribe_path(token: params[:token]), notice: notice
  end
end
