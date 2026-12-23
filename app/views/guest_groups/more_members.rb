# frozen_string_literal: true

class Views::GuestGroups::MoreMembers < Views::Base
  def self.dom_id(guest_group) = "guest-group-#{guest_group.id}-more-members"

  def initialize(guest_group:, count:, query_params: {})
    @guest_group = guest_group
    @count = count
    @query_params = query_params
  end

  def view_template
    tbody(
      id:    self.class.dom_id(@guest_group),
      class: "border border-primary/30 [tbody:has(tr[data-id])+&]:[border-top-style:dashed] [tbody:not(:has(tr[data-id]))+&>tr>td]:pt-4",
      data:  { more_members: "" }
    ) do
      TableRow(class: "hover:bg-transparent") do
        TableCell(class: "w-px")
        TableCell(class: "w-px")
        TableCell(colspan: "8") do
          a(
            href:  group_members_guests_path(@query_params.merge(guest_group_id: @guest_group.id)),
            class: "text-sm font-medium text-blue-600 underline-offset-4 hover:text-blue-700 hover:underline dark:text-blue-400",
            aria:  { label: "Show #{@count} more #{"member".pluralize(@count)} of #{@guest_group.name}" },
            data:  { turbo_stream: true }
          ) { "Show More" }
        end
      end
    end
  end
end
