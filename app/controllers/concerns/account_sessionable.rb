module AccountSessionable
  extend ActiveSupport::Concern

  def set_account_session(account)
    session[:account_id] = account.id
    session.delete(:account_selection_cleared)
  end

  def clear_account_session
    session.delete(:account_id)
    session[:account_selection_cleared] = true
  end

  def current_account
    @current_account ||= Account.find_by(id: session[:account_id])
  end

  def require_account
    return if current_account

    account = first_account unless session[:account_selection_cleared]
    if account
      set_account_session(account)
      @current_account = account
    else
      redirect_to root_path, alert: "Select an account to continue."
    end
  end

  def first_account
    current_user&.accounts&.order(:created_at)&.first
  end

  def app_home
    current_event ? event_path(current_event) : root_path
  end

  def current_account_owner?
    current_account_user&.owner? || false
  end

  def require_account_owner
    return if current_account_owner?

    deny_non_owner
  end

  def current_business_owner?
    current_account&.business? && current_account_owner?
  end

  def require_business_owner
    return if current_business_owner?

    deny_non_owner
  end

  def deny_non_owner(redirect: nil)
    respond_to do |format|
      format.turbo_stream { head :forbidden }
      format.html { redirect_to(redirect || root_path, alert: "Only the account owner can do that.") }
    end
  end

  def current_account_user
    return unless current_account
    return @current_account_user if defined?(@current_account_user)

    @current_account_user = current_account.account_users.find_by(user: current_user)
  end

  def limited_access?
    return false unless current_account
    return @limited_access if defined?(@limited_access)

    @limited_access = current_account_user&.limited_access? || false
  end

  def visible_event_suppliers
    limited_access? ? current_event.event_suppliers.not_status_cancelled : current_event.event_suppliers
  end

  def visible_event_venues
    limited_access? ? current_event.event_venues.not_status_cancelled : current_event.event_venues
  end

  def require_full_access
    return unless limited_access?

    respond_to do |format|
      format.turbo_stream { head :forbidden }
      format.html { redirect_to app_home, alert: "You don't have access to that." }
    end
  end

  def enter_account(account)
    return root_path unless account

    set_account_session(account)
    clear_event_session

    event = account.visible_events_for(current_user).order(:created_at).first
    return account.business? ? events_path : root_path unless event

    set_event_session(event)
    event_path(event)
  end

  def set_event_session(event)
    session[:event_id] = event.id
    @current_event = event
  end

  def clear_event_session
    session.delete(:event_id)
    @current_event = nil
  end

  def accessible_events
    return Event.none unless current_account

    @accessible_events ||= current_account.visible_events_for(current_user, membership: current_account_user)
  end

  def current_event
    @current_event ||= accessible_events.find_by(id: session[:event_id])
  end

  def require_event
    return if current_event

    event = accessible_events.order(:created_at).first
    if event
      set_event_session(event)
      @current_event = event
    elsif current_business_owner?
      redirect_to events_path, alert: "Add your first event to get started."
    elsif current_account&.business?
      redirect_to events_path, alert: "You haven't been assigned to an event yet."
    else
      redirect_to root_path, alert: "Please set up an event first."
    end
  end
end
