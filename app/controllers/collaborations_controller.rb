class CollaborationsController < ApplicationController
  include PublicSurface

  skip_before_action :authenticate_user!
  skip_around_action :use_event_time_zone

  before_action :set_invite

  def show
    if user_signed_in?
      render Views::Collaborations::Show.new(invite: @invite, current_user: current_user)
    elsif existing_user?
      session[:pending_collaboration_token] = @invite.token
      render Views::Collaborations::Show.new(invite: @invite, current_user: nil, existing_user: true)
    else
      render Views::Collaborations::Show.new(invite: @invite, current_user: nil, user: User.new(email: @invite.email))
    end
  end

  def accept
    unless @invite.pending?
      return redirect_to collaboration_path(token: @invite.token),
                         alert: "This invite is no longer valid."
    end

    user = current_user || build_user
    if user.nil?
      return render Views::Collaborations::Show.new(invite: @invite, current_user: nil, user: @new_user),
                    status: :unprocessable_entity
    end

    result = Accounts::AcceptCollaboratorInvite.new(invite: @invite, user: user).call

    if result.success?
      session.delete(:pending_collaboration_token)
      redirect_to app_url(joined_path(result.account)),
                  notice: "You've joined #{result.account.name}."
    else
      redirect_to collaboration_path(token: @invite.token), alert: result.error
    end
  end

  private

  # After joining, drop the collaborator into the account's event. Sets the
  # account/event session so the sidebar resolves current_account/current_event.
  def joined_path(account)
    set_account_session(account)
    event = account.events.order(:created_at).first

    if event
      set_event_session(event)
      event_path(event)
    else
      account_path(account)
    end
  end

  def set_invite
    @invite = AccountCollaboratorInvite.find_by(token: params[:token])
    return if @invite

    render Views::Collaborations::Show.new(invite: nil, current_user: current_user), status: :not_found
  end

  # Builds and signs in a brand-new user from the registration form. Returns nil
  # (and assigns @new_user with errors) when the user can't be saved.
  def build_user
    @new_user = User.new(invite_user_params.merge(email: @invite.email))
    @new_user.skip_confirmation!
    if @new_user.save
      sign_in(@new_user)
      @new_user
    end
  end

  def existing_user?
    User.exists?(email: @invite.email)
  end

  def invite_user_params
    params.expect(user: [ :first_name, :last_name, :password, :password_confirmation ])
  end
end
