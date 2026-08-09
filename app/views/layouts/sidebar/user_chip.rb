# frozen_string_literal: true

class Views::Layouts::Sidebar::UserChip < Views::Base
  def self.dom_id = "sidebar-user-chip"

  def initialize(user:)
    @user = user
  end

  def view_template
    div(id: self.class.dom_id,
      class: "relative flex items-center gap-2 px-2 mb-2 " \
             "group-data-[collapsible=icon]:justify-center group-data-[collapsible=icon]:px-0") do
      Avatar(size: :sm, class: "peer/menu-button") do
        if @user&.avatar&.attached?
          AvatarImage(src: rails_blob_path(@user.avatar, disposition: :inline), alt: @user.full_name)
        else
          AvatarFallback { @user&.initials }
        end
      end
      span(aria_hidden: "true",
        class: "pointer-events-none absolute left-full top-1/2 z-50 ml-2 hidden -translate-y-1/2 " \
               "whitespace-nowrap rounded-md border bg-popover px-2 py-1 text-xs text-popover-foreground shadow-md " \
               "group-data-[collapsible=icon]:peer-hover/menu-button:block " \
               "group-data-[collapsible=icon]:peer-focus-visible/menu-button:block") { @user&.full_name }
      span(class: "text-sm font-medium truncate group-data-[collapsible=icon]:hidden") { @user&.first_name }
    end
  end
end
