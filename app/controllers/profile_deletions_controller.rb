class ProfileDeletionsController < ApplicationController
  before_action :require_turbo_frame, only: :new

  def new
    render_sheet_panel(
      frame_id: Views::Users::DeletionForm.frame_id,
      content:  deletion_form_view
    )
  end

  def create
    result = Users::Destroy.new(
      user:         current_user,
      password:     deletion_params[:password],
      confirmation: deletion_params[:confirmation]
    ).call

    if result.success?
      respond_with_destroyed
    else
      respond_with_form_error(result.errors)
    end
  end

  private

  def sheet_frame_fallback_path = app_home

  def respond_with_destroyed
    sign_out(:user)
    notice = "Your account has been deleted."
    flash[:notice] = notice

    respond_to do |format|
      format.turbo_stream { render turbo_stream: redirect_stream(after_sign_out_path_for(:user)) }
      format.html { redirect_to after_sign_out_path_for(:user), notice: notice }
    end
  end

  def respond_with_form_error(errors)
    alert = errors.values.first

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::Users::DeletionForm.dom_id, deletion_form_view(errors)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to app_home, alert: alert }
    end
  end

  def deletion_form_view(errors = {})
    Views::Users::DeletionForm.new(
      owned_accounts:  current_user.owned_accounts.order(:name).to_a,
      shared_accounts: current_user.shared_owned_accounts.order(:name).to_a,
      errors:          errors,
      form_id:         Views::Users::DeletionForm.dom_id
    )
  end

  def deletion_params
    params.expect(profile_deletion: [ :password, :confirmation ])
  end
end
