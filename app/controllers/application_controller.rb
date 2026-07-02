class ApplicationController < ActionController::Base
  include AccountSessionable
  include SubdomainHost

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  before_action :scope_session_to_registrable_domain
  before_action :authenticate_user!
  around_action :use_event_time_zone

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :current_account, :current_event, :current_account_owner?

  def use_event_time_zone(&block)
    zone = current_event&.time_zone
    zone.present? ? Time.use_zone(zone, &block) : yield
  end

  # Login happens on the public `www` surface; send the user into the `app`
  # surface afterwards (no-op host-wise on single-surface hosts like localhost).
  def after_sign_in_path_for(resource)
    if (token = session[:pending_collaboration_token]).present?
      return collaboration_path(token: token)
    end

    app_url(account_landing_path(resource))
  end

  # Sign-out happens inside `app`; return the user to the public `www` landing.
  def after_sign_out_path_for(resource)
    multi_surface_host? ? www_url("/") : super
  end

  private

  def account_landing_path(resource)
    accounts = resource.accounts
    if accounts.size == 1
      account = accounts.first
      set_account_session(account)
      events = account.events
      events.size == 1 ? event_path(events.first) : events_path
    else
      accounts_path
    end
  end
end
