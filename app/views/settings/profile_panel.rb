# frozen_string_literal: true

class Views::Settings::ProfilePanel < Views::Base
  def self.dom_id = "profile-details"

  def initialize(user:)
    @user = user
  end

  def view_template
    div(id: self.class.dom_id, class: "space-y-6") do
      div(class: "flex items-start justify-between gap-3") do
        div do
          Heading(level: 2) { "Profile" }
          Text(size: "2", weight: "muted") { "Your name, contact details and profile picture" }
        end
        edit_sheet
      end

      Card do
        CardContent(class: "pt-6") do
          div(class: "flex flex-col gap-6 sm:flex-row sm:items-start") do
            div(class: "shrink-0") { render_avatar }

            div(class: "grid min-w-0 flex-1 grid-cols-1 gap-x-4 gap-y-5 sm:grid-cols-2") do
              detail_item("Name", icon: "user") { @user.full_name }
              detail_item("Email", icon: "envelope") { @user.email }
              detail_item("Phone", icon: "phone") { @user.phone.presence || "—" }
              detail_item("Address", icon: "map-pin", wrapper_class: "sm:col-span-2") { address_text }
            end
          end
        end
      end

      render_danger_zone
    end
  end

  private

  def render_danger_zone
    Card(class: "border-destructive/40") do
      CardContent(class: "pt-6 flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between") do
        div do
          Heading(level: 3, class: "text-base font-semibold") { "Delete account" }
          Text(size: "2", weight: "muted") { "Permanently delete your login, profile and the accounts you own." }
        end
        render Views::Shared::SheetFrame.new(
          frame_id: Views::Users::DeletionForm.frame_id,
          src:      new_profile_deletion_path,
          title:    "Delete your account"
        ) do
          SheetTrigger do
            Button(variant: :destructive, class: "gap-1.5 shrink-0") do
              heroicon "trash", variant: :outline, options: { class: "size-4" }
              plain "Delete account"
            end
          end
        end
      end
    end
  end

  def render_avatar
    Avatar(size: :xl) do
      if @user.avatar.attached?
        AvatarImage(src: rails_blob_path(@user.avatar, disposition: :inline), alt: @user.full_name)
      else
        AvatarFallback { @user.initials }
      end
    end
  end

  def address_text
    return "—" unless @user.address

    text = [ @user.address.lines.join(", "), @user.address.city_state_country ].compact_blank.join(", ")
    text.presence || "—"
  end

  def edit_sheet
    render Views::Shared::SheetFrame.new(
      frame_id: Views::Users::Form.frame_id,
      src:      edit_profile_path,
      title:    "Edit Profile"
    ) do
      SheetTrigger do
        Button(class: "gap-1.5 shrink-0") do
          heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
          plain "Edit"
        end
      end
    end
  end
end
