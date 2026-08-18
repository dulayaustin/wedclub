class ProfilesController < ApplicationController
  before_action :require_turbo_frame, only: :edit

  def edit
    render_sheet_panel(
      frame_id: Views::Users::Form.frame_id,
      content:  Views::Users::Form.new(user: current_user, form_id: Views::Users::Form.dom_id)
    )
  end

  def update
    purge_avatar if remove_avatar?

    if current_user.update(profile_params)
      respond_with_updated
    else
      respond_with_form_error(alert: "Could not update profile.")
    end
  end

  private

  def sheet_frame_fallback_path = settings_path

  def remove_avatar?
    params[:remove_avatar] == "1" && profile_params[:avatar].blank?
  end

  def purge_avatar
    current_user.avatar.purge_later if current_user.avatar.attached?
  end

  def respond_with_updated
    notice = "Profile updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ profile_panel_stream, sidebar_user_stream, toast_stream(notice) ]
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_form_error(alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ profile_form_stream, toast_stream(alert, variant: :error) ],
               status: :unprocessable_content
      end
      format.html { redirect_to app_home, alert: alert }
    end
  end

  def profile_panel_stream
    replace_view(
      Views::Settings::ProfilePanel.dom_id,
      Views::Settings::ProfilePanel.new(user: current_user)
    )
  end

  def sidebar_user_stream
    replace_view(
      Views::Layouts::Sidebar::UserChip.dom_id,
      Views::Layouts::Sidebar::UserChip.new(user: current_user)
    )
  end

  def profile_form_stream
    replace_view(
      Views::Users::Form.dom_id,
      Views::Users::Form.new(user: current_user, form_id: Views::Users::Form.dom_id)
    )
  end

  def profile_params
    params.expect(user: [ :first_name, :last_name, :phone, :avatar,
      { address_attributes: [ :id, :line1, :line2, :city, :state, :country ] } ])
  end
end
