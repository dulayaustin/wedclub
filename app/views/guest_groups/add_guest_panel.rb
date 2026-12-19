# frozen_string_literal: true

class Views::GuestGroups::AddGuestPanel < Views::Base
  def self.dom_id(guest_group) = "guest-group-#{guest_group.id}-add-guest"

  def self.frame_id(guest_group) = "#{dom_id(guest_group)}-frame"

  def self.results_dom_id(guest_group) = "#{dom_id(guest_group)}-results"

  def self.search_input_dom_id(guest_group) = "#{dom_id(guest_group)}-search"

  def initialize(guest_group:, search_query:, guests:, new_guest_form:)
    @guest_group = guest_group
    @search_query = search_query
    @guests = guests
    @new_guest_form = new_guest_form
  end

  def view_template
    Tabs(id: self.class.dom_id(@guest_group), default_value: "existing", class: "gap-4") do
      TabsList(class: "grid w-full grid-cols-2") do
        TabsTrigger(value: "existing") { "Existing guest" }
        TabsTrigger(value: "new") { "New guest" }
      end

      TabsContent(value: "existing", class: "space-y-4") do
        render_search
        turbo_frame_tag(self.class.results_dom_id(@guest_group), aria: { live: "polite" }) do
          render Views::GuestGroups::GuestSearchResults.new(
            guest_group:  @guest_group,
            search_query: @search_query,
            guests:       @guests
          )
        end
      end

      TabsContent(value: "new") { render @new_guest_form }
    end
  end

  private

  def render_search
    form(
      action: guest_group_guests_path(@guest_group),
      method: "get",
      role:   "search",
      data:   {
        controller:                               "ruby-ui--data-table-search",
        "ruby-ui--data-table-search-delay-value": 250,
        action:                                   "input->ruby-ui--data-table-search#submit",
        turbo_frame:                              self.class.results_dom_id(@guest_group)
      }
    ) do
      div(class: "relative") do
        heroicon "magnifying-glass",
          variant: :outline,
          options: { class: "pointer-events-none absolute left-2.5 top-1/2 size-4 -translate-y-1/2 text-muted-foreground", aria: { hidden: "true" } }
        Input(
          type:         :search,
          id:           self.class.search_input_dom_id(@guest_group),
          name:         "q",
          value:        @search_query,
          placeholder:  "Search guests by name",
          autocomplete: "off",
          class:        "pl-8",
          aria:         { label: "Search guests to add to #{@guest_group.name}" }
        )
      end
    end
  end
end
