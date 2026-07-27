# frozen_string_literal: true

class Views::Guests::EmptyRow < Views::Base
  def initialize(message: "No guests yet. Add your first guest!")
    @message = message
  end

  def view_template
    TableRow(id: "guests-empty-row") do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "7") do
        @message
      end
    end
  end
end
