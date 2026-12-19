# frozen_string_literal: true

class Views::GuestGroups::GuestSearchResults < Views::Base
  def self.row_dom_id(guest) = "guest-group-search-result-#{guest.id}"

  def initialize(guest_group:, search_query:, guests:)
    @guest_group = guest_group
    @search_query = search_query
    @guests = guests
  end

  def view_template
    if @search_query.blank?
      message("Search for a guest already on your list to move them into #{@guest_group.name}.")
    elsif @guests.empty?
      message("No guests outside this group match \"#{@search_query}\".")
    else
      render_guests
    end
  end

  private

  def render_guests
    ul(class: "divide-y divide-border rounded-md border border-border") do
      @guests.each { |guest| render_guest(guest) }
    end
  end

  def render_guest(guest)
    li(id: self.class.row_dom_id(guest), class: "flex items-center justify-between gap-3 px-3 py-2") do
      div(class: "min-w-0") do
        span(class: "block truncate font-medium", data: { guest_name: "" }) { guest.full_name }
        span(class: "block truncate text-xs text-muted-foreground") { current_group_label(guest) }
      end

      form(
        action: guest_group_guest_path(@guest_group, guest),
        method: "post",
        data:   { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" }
      ) do
        input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
        input(type: :hidden, name: "_method", value: "patch")
        Button(type: :submit, variant: :outline, size: :sm, aria: { label: "Add #{guest.full_name} to #{@guest_group.name}" }) do
          heroicon "plus", variant: :outline, options: { class: "size-4" }
          plain "Add"
        end
      end
    end
  end

  def current_group_label(guest)
    guest.guest_group ? "In #{guest.guest_group.name}" : "No group"
  end

  def message(text)
    p(class: "text-center text-sm text-muted-foreground") { text }
  end
end
