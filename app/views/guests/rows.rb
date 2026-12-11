# frozen_string_literal: true

class Views::Guests::Rows < Views::Base
  def initialize(guests:, reorderable: false)
    @guests = guests
    @reorderable = reorderable
  end

  def view_template
    @guests.each { |guest| render Views::Guests::Row.new(guest: guest, reorderable: @reorderable) }
  end
end
