class NotificationsController < ApplicationController
  before_action :require_account

  # Marks the notification read on the way through, then continues to its subject.
  def update
    notification = scoped_notifications.find_by(id: params[:id])
    return head(:not_found) if notification.nil?

    notification.mark_as_read!
    redirect_to internal_path(notification.url)
  end

  # Dismisses one notification; the shared activity is left untouched.
  def destroy
    notification = scoped_notifications.find_by(id: params[:id])
    return head(:not_found) if notification.nil?

    notification.destroy
    respond_with_bell
  end

  def mark_all_read
    scoped_notifications.unread.update_all(read_at: Time.current)
    respond_with_bell
  end

  private

  def scoped_notifications
    current_user.notifications.where(account: current_account)
  end

  # Stored url strings are only ever followed as same-origin paths.
  def internal_path(url)
    return root_path if url.blank?
    return root_path unless url.start_with?("/") && !url.start_with?("//")

    url
  end

  def respond_with_bell
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "notification-bell",
          render_to_string(Views::Shared::NotificationBell.new, layout: false)
        )
      end
      format.html { redirect_back fallback_location: root_path }
    end
  end
end
