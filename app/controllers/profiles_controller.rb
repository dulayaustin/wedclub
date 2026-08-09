class ProfilesController < ApplicationController
  def update
    purge_avatar if remove_avatar?

    if current_user.update(profile_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [ profile_panel_stream, sidebar_user_stream ]
        end
        format.html { redirect_to app_home }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: profile_form_stream, status: :unprocessable_content
        end
        format.html { redirect_to app_home, alert: "Could not update profile." }
      end
    end
  end

  private

  def remove_avatar?
    params[:remove_avatar] == "1" && profile_params[:avatar].blank?
  end

  def purge_avatar
    current_user.avatar.purge_later if current_user.avatar.attached?
  end

  def profile_panel_stream
    turbo_stream.replace("profile-details",
      render_to_string(Views::Settings::ProfilePanel.new(user: current_user), layout: false))
  end

  def sidebar_user_stream
    turbo_stream.replace("sidebar-user-chip",
      render_to_string(Views::Layouts::Sidebar::UserChip.new(user: current_user), layout: false))
  end

  def profile_form_stream
    turbo_stream.replace("profile-settings-form",
      render_to_string(Views::Users::Form.new(user: current_user,
        form_id: "profile-settings-form"), layout: false))
  end

  def profile_params
    params.expect(user: [ :first_name, :last_name, :phone, :avatar,
      { address_attributes: [ :id, :line1, :line2, :city, :state, :country ] } ])
  end
end
