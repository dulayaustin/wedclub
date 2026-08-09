# frozen_string_literal: true

# Bell + dropdown of the current user's notifications for the current account.
# The stable dom id lets NotificationsController replace it via turbo_stream
# after a read/mark-all-read.
class Views::Shared::NotificationBell < Views::Base
  DISPLAY_LIMIT = 10

  def self.dom_id = "notification-bell"

  def view_template
    div(id: self.class.dom_id, class: "shrink-0") do
      render_menu if current_account
    end
  end

  private

  def render_menu
    DropdownMenu(options: { placement: "bottom-end" }) do
      DropdownMenuTrigger do
        render_trigger
      end
      DropdownMenuContent(class: "w-80") do
        render_header
        DropdownMenuSeparator()
        render_items
      end
    end
  end

  def notifications
    @notifications ||= current_user.notifications.where(account: current_account)
  end

  def unread_count
    @unread_count ||= notifications.unread.count
  end

  def render_trigger
    Button(variant: :ghost, icon: true, class: "relative", aria_label: "Notifications") do
      heroicon "bell", variant: :outline, options: { class: "size-5" }
      if unread_count.positive?
        Badge(variant: :destructive, size: :sm, class: "absolute -top-1 -right-1") do
          unread_count > 9 ? "9+" : unread_count.to_s
        end
      end
    end
  end

  def render_header
    div(class: "flex items-center justify-between gap-2 px-2 py-1.5") do
      DropdownMenuLabel(class: "p-0") { "Notifications" }
      if unread_count.positive?
        Form(action: mark_all_read_notifications_path, method: :post, class: "contents") do
          input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
          Button(type: :submit, variant: :link, size: :sm, class: "h-auto p-0 text-xs") { "Mark all read" }
        end
      end
    end
  end

  def render_items
    recent = notifications.recent.with_content.limit(DISPLAY_LIMIT)

    if recent.empty?
      p(class: "px-2 py-4 text-center text-sm text-muted-foreground") { "You're all caught up." }
      return
    end

    recent.each { |notification| render_item(notification) }
  end

  # The whole row is one submit button rather than a link: opening a
  # notification marks it read, then the controller redirects to the subject.
  # A form can't nest inside DropdownMenuItem's <a>, hence the hand-built row.
  def render_item(notification)
    # Default tippy placement "top" opens over the dropdown header; drop from
    # the row instead.
    ContextMenu(options: { placement: "bottom-start" }) do
      ContextMenuTrigger do
        render_item_row(notification)
      end
      ContextMenuContent(class: "w-40") do
        # Anchors rather than forms: ContextMenuContent clones its markup out of
        # a <template> into a tippy popup, and Turbo's document-level handler
        # picks these up wherever they land. `pl-2` overrides the component's
        # default `pl-8` (checkmark room this menu doesn't use).
        ContextMenuItem(href: notification_path(notification),
                        data_turbo_method: :patch,
                        class: "gap-2 pl-2") do
          heroicon "eye", variant: :outline, options: { class: "size-4 shrink-0" }
          plain "View"
        end
        ContextMenuItem(href: notification_path(notification),
                        data_turbo_method: :delete,
                        class: "gap-2 pl-2 text-destructive hover:bg-destructive/10 hover:text-destructive") do
          heroicon "trash", variant: :outline, options: { class: "size-4 shrink-0" }
          plain "Remove"
        end
      end
    end
  end

  def render_item_row(notification)
    Form(action: notification_path(notification), method: :post, class: "block") do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      button(type: "submit", class: item_class(notification)) do
        render_unread_dot(notification)
        div(class: "flex min-w-0 flex-1 flex-col gap-0.5 text-left") do
          span(class: title_class(notification)) { notification.title }
          span(class: "text-xs text-muted-foreground") { notification.body } if notification.body.present?
        end
      end
    end
  end

  # Unread rows get a filled dot coloured by urgency; read rows get an empty
  # slot of the same width so titles stay aligned.
  def render_unread_dot(notification)
    if notification.read?
      span(class: "size-2 shrink-0 self-center", aria_hidden: "true")
    else
      span(class: [ "size-2 shrink-0 self-center rounded-full", dot_color(notification) ],
           aria_label: "Unread")
    end
  end

  DOT_COLORS = {
    "payment_overdue"   => "bg-red-500",
    "payment_due_today" => "bg-amber-500",
    "payment_due_soon"  => "bg-sky-500"
  }.freeze

  def dot_color(notification)
    DOT_COLORS.fetch(notification.kind, "bg-primary")
  end

  def item_class(notification)
    [
      "flex w-full cursor-pointer items-start gap-2 rounded-sm px-2 py-1.5 text-sm",
      "transition-colors hover:bg-accent hover:text-accent-foreground",
      ("text-muted-foreground" if notification.read?)
    ]
  end

  def title_class(notification)
    notification.read? ? "truncate" : "truncate font-medium"
  end
end
