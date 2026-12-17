# frozen_string_literal: true

class Views::Layouts::Sidebar::Event < Views::Base
  SubmenuItem = Data.define(:label, :href)

  def self.current_event_dom_id = "sidebar-current-event"

  def initialize(title: nil, subtitle: nil, actions: nil, header: nil)
    @title = title
    @subtitle = subtitle
    @actions = actions
    @header = header
  end

  def view_template(&block)
    SidebarWrapper(class: "h-svh") do
      Sidebar(collapsible: :icon, open: sidebar_open?) do
        SidebarHeader { render_logo }
        SidebarContent(data: {
          controller: "sidebar-tooltip",
          action: "mouseover->sidebar-tooltip#anchor focusin->sidebar-tooltip#anchor"
        }) { render_nav }
        SidebarFooter { render_footer }
        SidebarRail()
      end
      SidebarInset(class: "overflow-auto p-4 md:p-8") do
        render_topbar
        yield
      end
    end
  end

  private

  def render_topbar
    div(class: [ "mb-6 grid grid-cols-[1fr_auto] items-start gap-x-3 gap-y-4 md:gap-y-0",
                ("md:grid-cols-[1fr_auto_auto]" unless @header) ]) do
      SidebarTrigger(class: "-ml-1 col-start-1 row-start-1 shrink-0 justify-self-start md:hidden")

      div(class: [ "col-start-2 row-start-1 justify-self-end md:row-start-1",
                  ("md:col-start-3" unless @header) ]) do
        render Views::Shared::NotificationBell.new
      end

      if @header
        div(class: "col-span-2 col-start-1 row-start-2 min-w-0 md:col-span-1 md:row-start-1") { @header.call }
      else
        div(class: "col-start-1 row-start-2 min-w-0 md:row-start-1") do
          if @title
            Heading(level: 1) { @title }
            Text(size: "2", weight: "muted") { @subtitle } if @subtitle
          end
        end

        if @actions
          div(class: "col-start-2 row-start-2 flex shrink-0 items-center gap-2 justify-self-end md:row-start-1") do
            @actions.call
          end
        end
      end
    end
  end

  def render_logo
    a(href: root_path, class: "flex items-center gap-2 text-sidebar-foreground no-underline") do
      render Components::Logo.new(class_name: "size-8")
      span(class: "font-semibold group-data-[collapsible=icon]:hidden") { "Wedclub" }
    end
    if current_event && !current_account.business?
      p(class: "text-xs text-sidebar-foreground/70 truncate px-2 group-data-[collapsible=icon]:hidden") { current_event.title }
    end
  end

  def render_nav
    if current_event
      SidebarGroup do
        current_account.business? ? render_current_event : SidebarGroupLabel { "Event" }
        SidebarGroupContent do
          SidebarMenu { render_event_items }
        end
      end

      SidebarSeparator()
    end

    SidebarGroup do
      SidebarGroupContent do
        SidebarMenu do
          render_all_events_item if current_account&.business?
          SidebarMenuItem { render_settings_dialog }
        end
      end
    end
  end

  def render_current_event
    div(id: self.class.current_event_dom_id, class: "px-2 pb-2 group-data-[collapsible=icon]:hidden") do
      p(class: "text-xs text-sidebar-foreground/70") { "Viewing" }
      p(class: "truncate text-sm font-semibold text-sidebar-foreground", title: current_event.title) { current_event.title }
    end
  end

  def render_all_events_item
    SidebarMenuItem do
      SidebarMenuButton(as: :a, href: events_path, active: active_link?(events_path, exact: true)) do
        heroicon "calendar-days", variant: :outline, options: { class: "size-4" }
        span { "All Events" }
      end
      sidebar_tooltip "All Events"
    end
  end

  def render_event_items
    SidebarMenuItem do
      SidebarMenuButton(as: :a, href: event_path(current_event), active: active_link?(event_path(current_event), exact: true)) do
        heroicon "squares-2x2", variant: :outline, options: { class: "size-4" }
        span { "Overview" }
      end
      sidebar_tooltip "Overview"
    end
    unless limited_access?
      SidebarMenuItem do
        SidebarMenuButton(as: :a, href: budget_plan_path, active: active_link?(budget_plan_path)) do
          heroicon "calculator", variant: :outline, options: { class: "size-4" }
          span { "Budget" }
        end
        sidebar_tooltip "Budget"
      end
    end
    SidebarMenuItem do
      SidebarMenuButton(as: :a, href: event_suppliers_path, active: active_link?(event_suppliers_path)) do
        heroicon "briefcase", variant: :outline, options: { class: "size-4" }
        span { "Suppliers" }
      end
      sidebar_tooltip "Suppliers"
    end
    SidebarMenuItem do
      Collapsible(open: venues_menu_open?, class: "group/venues") do
        SidebarMenuButton(as: :a, href: event_venues_path, active: active_link?(event_venues_path, exact: true)) do
          heroicon "map-pin", variant: :outline, options: { class: "size-4" }
          span { "Venues" }
        end
        sidebar_tooltip "Venues"
        SidebarMenuAction(data: { action: "click->ruby-ui--collapsible#toggle" }) do
          heroicon "chevron-up", variant: :outline, options: {
            class: "cursor-pointer transition-transform duration-200 group-data-[open]/venues:rotate-180"
          }
        end
        CollapsibleContent do
          SidebarMenuSub do
            SidebarMenuSubItem do
              SidebarMenuSubButton(as: :a, href: venue_href("ceremony"), active: active_link?(venue_href("ceremony"))) do
                span { "Ceremony" }
              end
            end
            SidebarMenuSubItem do
              SidebarMenuSubButton(as: :a, href: venue_href("reception"), active: active_link?(venue_href("reception"))) do
                span { "Reception" }
              end
            end
          end
        end
      end
    end
    SidebarMenuItem { render_submenu("Guests", icon: "users", items: guests_submenu_items) }
    SidebarMenuItem do
      SidebarMenuButton(as: :a, href: checklists_path, active: active_link?(checklists_path)) do
        heroicon "clipboard-document-check", variant: :outline, options: { class: "size-4" }
        span { "Checklists" }
      end
      sidebar_tooltip "Checklists"
    end
    unless limited_access?
      SidebarMenuItem do
        SidebarMenuButton(as: :a, href: financial_report_path, active: active_link?(financial_report_path)) do
          heroicon "banknotes", variant: :outline, options: { class: "size-4" }
          span { "Financial Report" }
        end
        sidebar_tooltip "Financial Report"
      end
    end
  end

  def guests_submenu_items
    items = [ SubmenuItem.new(label: "List", href: guests_path) ]
    items << SubmenuItem.new(label: "RSVP Settings", href: rsvp_page_path) unless limited_access?
    items
  end

  def render_submenu(label, icon:, items:)
    active = items.any? { |item| active_link?(item.href) }

    render_submenu_accordion(label, icon: icon, items: items, open: active)
    render_submenu_flyout(label, icon: icon, items: items, active: active)
  end

  def render_submenu_accordion(label, icon:, items:, open:)
    Collapsible(open: open, class: "group/submenu group-data-[collapsible=icon]:hidden") do
      SidebarMenuButton(
        type: :button,
        class: "cursor-pointer",
        aria: { expanded: open.to_s },
        data: { ruby_ui__collapsible_target: "trigger", action: "click->ruby-ui--collapsible#toggle" }
      ) do
        heroicon icon, variant: :outline, options: { class: "size-4" }
        span { label }
        heroicon "chevron-up", variant: :outline, options: {
          class: "-mr-0.5 ml-auto size-4 transition-transform duration-200 group-data-[open]/submenu:rotate-180"
        }
      end
      CollapsibleContent do
        SidebarMenuSub do
          items.each do |item|
            SidebarMenuSubItem do
              SidebarMenuSubButton(as: :a, href: item.href, active: active_link?(item.href)) { span { item.label } }
            end
          end
        end
      end
    end
  end

  def render_submenu_flyout(label, icon:, items:, active:)
    DropdownMenu(class: "hidden group-data-[collapsible=icon]:block") do
      DropdownMenuTrigger do
        SidebarMenuButton(type: :button, active: active, class: "cursor-pointer") do
          heroicon icon, variant: :outline, options: { class: "size-4" }
          span { label }
        end
        sidebar_tooltip label
      end
      DropdownMenuContent(side: :right, align: :start, side_offset: 8, class: "w-48") do
        DropdownMenuLabel { label }
        items.each do |item|
          current = active_link?(item.href)
          DropdownMenuItem(
            href: item.href,
            class: [ "cursor-pointer no-underline", ("bg-accent font-medium" if current) ],
            aria: { current: ("page" if current) }
          ) { item.label }
        end
      end
    end
  end

  def render_settings_dialog
    Dialog do
      DialogTrigger(class: "block w-full") do
        SidebarMenuButton(class: "cursor-pointer") do
          heroicon "cog-6-tooth", variant: :outline, options: { class: "size-4" }
          span { "Settings" }
        end
        sidebar_tooltip "Settings"
      end
      DialogContent(size: :xl, class: "max-w-5xl w-[95vw] h-[85vh] gap-0 overflow-hidden p-0") do
        turbo_frame_tag "settings_panel", src: settings_path, class: "flex min-h-0 flex-1 flex-col", data: { turbo_prefetch: "false" } do
          DialogHeader(class: "shrink-0 border-b px-6 py-4 text-left") do
            DialogTitle { "Settings" }
          end
          div(class: "p-6") do
            Text(size: "2", weight: "muted") { "Loading…" }
          end
        end
      end
    end
  end

  def render_footer
    render Views::Layouts::Sidebar::UserChip.new(user: current_user)
    Form(action: destroy_user_session_path, method: :post, class: "w-full", data: { turbo: "false" }) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "delete")
      SidebarMenu do
        SidebarMenuItem do
          SidebarMenuButton(type: :submit, class: "cursor-pointer text-muted-foreground") do
            heroicon "arrow-right-start-on-rectangle", variant: :outline, options: { class: "size-4" }
            span { "Sign Out" }
          end
          sidebar_tooltip "Sign Out"
        end
      end
    end
  end

  def sidebar_tooltip(label)
    span(aria_hidden: "true",
      data: { sidebar: "menu-tooltip" },
      class: "pointer-events-none fixed z-50 hidden -translate-y-1/2 " \
             "whitespace-nowrap rounded-md border bg-popover px-2 py-1 text-xs text-popover-foreground shadow-md " \
             "group-data-[collapsible=icon]:peer-hover/menu-button:block " \
             "group-data-[collapsible=icon]:peer-focus-visible/menu-button:block") { label }
  end

  def sidebar_open?
    cookies[:sidebar_state] != "false"
  end

  def active_link?(href, exact: false)
    exact ? request.path == href : request.path == href || request.path.start_with?("#{href}/")
  end

  def venues_menu_open?
    request.path.start_with?("/event_venues")
  end

  def event_venues_by_role
    @event_venues_by_role ||= current_event ? visible_event_venues.index_by(&:role) : {}
  end

  def venue_href(role)
    venue = event_venues_by_role[role]
    venue ? event_venue_path(venue) : event_venue_role_path(role)
  end
end
