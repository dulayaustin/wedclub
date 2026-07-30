module AccountSessionable
  extend ActiveSupport::Concern

  def set_account_session(account)
    session[:account_id] = account.id
  end

  def clear_account_session
    session.delete(:account_id)
  end

  def current_account
    @current_account ||= Account.find_by(id: session[:account_id])
  end

  def require_account
    redirect_to accounts_path unless current_account
  end

  def current_account_owner?
    current_account&.owned_by?(current_user)
  end

  def require_account_owner
    return if current_account_owner?

    deny_non_owner
  end

  def deny_non_owner(redirect: nil)
    respond_to do |format|
      format.turbo_stream { head :forbidden }
      format.html { redirect_to(redirect || root_path, alert: "Only the account owner can do that.") }
    end
  end

  def enter_account_path(account)
    return accounts_path unless account

    set_account_session(account)
    clear_event_session

    event = account.events.first
    return accounts_path unless event

    set_event_session(event)
    event_path(event)
  end

  def set_event_session(event)
    session[:event_id] = event.id
  end

  def clear_event_session
    session.delete(:event_id)
  end

  def current_event
    @current_event ||= current_account&.events&.find_by(id: session[:event_id])
  end

  def require_event
    return if current_event

    event = current_account&.events&.first
    if event
      set_event_session(event)
      @current_event = event
    else
      redirect_to accounts_path, alert: "Please set up an event first."
    end
  end
end
