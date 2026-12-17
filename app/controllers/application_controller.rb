class ApplicationController < ActionController::Base
  include AccountSessionable
  include SubdomainHost
  include PageMetadata
  include TurboStreamRendering
  include SheetFramable

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern, unless: :open_to_every_browser?

  before_action :scope_session_to_registrable_domain
  before_action :mark_app_surface_noindex
  before_action :authenticate_user!
  around_action :use_event_time_zone

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  def open_to_every_browser? = false

  helper_method :current_account, :current_event, :current_account_owner?, :current_business_owner?, :accessible_events, :limited_access?, :visible_event_venues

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

    app_url(account_landing(resource))
  end

  # Sign-out happens inside `app`; return the user to the public `www` landing.
  def after_sign_out_path_for(resource)
    multi_surface_host? ? www_url("/") : super
  end

  private

  def account_landing(resource)
    enter_account(resource.accounts.order(:created_at).first)
  end
end
