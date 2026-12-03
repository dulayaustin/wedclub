# frozen_string_literal: true

class Views::Guests::EmptyRow < Views::Base
  def self.dom_id = "guests-empty-row"

  def initialize(message: "No guests yet. Add your first guest!", reorderable: false)
    @message = message
    @reorderable = reorderable
  end

  def view_template
    TableRow(id: self.class.dom_id) do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: @reorderable ? "8" : "7") do
        @message
      end
    end
  end
end
