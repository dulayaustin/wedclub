# frozen_string_literal: true

class Views::Layouts::Sidebar::UserChip < Views::Base
  def initialize(user:)
    @user = user
  end

  def view_template
    div(id: "sidebar-user-chip", class: "flex items-center gap-2 px-2 mb-2") do
      Avatar(size: :sm) do
        if @user&.avatar&.attached?
          AvatarImage(src: rails_blob_path(@user.avatar, disposition: :inline), alt: @user.full_name)
        else
          AvatarFallback { @user&.initials }
        end
      end
      span(class: "text-sm font-medium truncate group-data-[collapsible=icon]:hidden") { @user&.first_name }
    end
  end
end
