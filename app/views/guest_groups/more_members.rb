# frozen_string_literal: true

class Views::GuestGroups::MoreMembers < Views::Base
  def self.dom_id(guest_group) = "guest-group-#{guest_group.id}-more-members"

  def initialize(guest_group:, count:, query_params: {})
    @guest_group = guest_group
    @count = count
    @query_params = query_params
  end

  def view_template
    tbody(id: self.class.dom_id(@guest_group), class: "border border-primary/30") do
      tr do
        td(colspan: "10", class: "px-4 pb-3 pt-4 text-center") do
          a(
            href:  group_members_guests_path(@query_params.merge(guest_group_id: @guest_group.id)),
            class: "text-sm font-medium text-primary underline-offset-4 hover:underline",
            aria:  { label: "Show #{@count} more #{"member".pluralize(@count)} of #{@guest_group.name}" },
            data:  { turbo_stream: true }
          ) { "Show More" }
        end
      end
    end
  end
end
