# frozen_string_literal: true

class Views::EventVenues::EmptyRow < Views::Base
  def view_template
    TableRow(id: "event-venues-empty-row") do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "7") do
        "No venues assigned yet."
      end
    end
  end
end
