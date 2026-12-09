# frozen_string_literal: true

class Views::GuestGroups::Section < Views::Base
  include Views::Guests::SortableList

  EMPTY_MESSAGE = "No guests in this group yet. Drag a guest here or pick this group when editing a guest."
  STATIC_EMPTY_MESSAGE = "No guests in this group yet."

  def self.body_dom_id(guest_group) = "guest-group-#{guest_group.id}"

  def initialize(guest_group:, guests: [], reorderable: true, empty_message: nil)
    @guest_group = guest_group
    @guests = guests
    @reorderable = reorderable
    @empty_message = empty_message || (reorderable ? EMPTY_MESSAGE : STATIC_EMPTY_MESSAGE)
  end

  def view_template
    render Views::GuestGroups::Legend.new(guest_group: @guest_group)

    TableBody(
      id:    self.class.body_dom_id(@guest_group),
      class: "border border-primary/30 [&>tr:first-child>td]:pt-4",
      data:  (@reorderable ? sortable_list_data(@guest_group.id) : {})
    ) do
      @guests.each { |guest| render Views::Guests::Row.new(guest: guest, reorderable: @reorderable) }
      render Views::GuestGroups::PlaceholderRow.new(message: @empty_message)
    end
  end
end
