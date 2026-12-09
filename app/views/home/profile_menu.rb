# frozen_string_literal: true

class Views::Home::ProfileMenu < Views::Base
  def initialize(user:)
    @user = user
  end

  def view_template
    DropdownMenu(modal: false, options: { placement: "bottom-end" }) do
      DropdownMenuTrigger { render_trigger }
      DropdownMenuContent(class: "w-56") do
        render_identity
        DropdownMenuSeparator()
        render_open_app_item
        render_sign_out_form
      end
    end
  end

  private

  def render_trigger
    button(type: "button",
      aria_label: "Account menu",
      aria_haspopup: "menu",
      class: "cursor-pointer rounded-full focus-visible:outline-none focus-visible:ring-2 " \
             "focus-visible:ring-ring focus-visible:ring-offset-2 focus-visible:ring-offset-background") do
      Avatar(size: :md) do
        if @user.avatar.attached?
          AvatarImage(src: rails_blob_path(@user.avatar, disposition: :inline), alt: @user.full_name)
        else
          AvatarFallback { @user.initials }
        end
      end
    end
  end

  def render_identity
    div(class: "flex flex-col gap-0.5 px-2 py-1.5") do
      span(class: "truncate text-sm font-medium") { @user.full_name }
      span(class: "truncate text-xs text-muted-foreground") { @user.email }
    end
  end

  def render_open_app_item
    DropdownMenuItem(href: account_session_path, class: "gap-2") do
      heroicon "arrow-top-right-on-square", variant: :outline, options: { class: "size-4 shrink-0" }
      plain "Open App"
    end
  end

  def render_sign_out_form
    Form(action: destroy_user_session_path, method: :post, class: "block", data: { turbo: "false" }) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "delete")

      button(type: "submit", role: "menuitem",
        class: "flex w-full cursor-pointer select-none items-center gap-2 rounded-sm px-2 py-1.5 " \
               "text-sm text-muted-foreground hover:bg-accent hover:text-accent-foreground") do
        heroicon "arrow-right-start-on-rectangle", variant: :outline, options: { class: "size-4 shrink-0" }
        plain "Sign Out"
      end
    end
  end
end
