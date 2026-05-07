# frozen_string_literal: true

class Views::Events::EmptyRow < Views::Base
  def view_template
    TableRow(id: "events-empty-row") do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "3") do
        "No events yet."
      end
    end
  end
end
