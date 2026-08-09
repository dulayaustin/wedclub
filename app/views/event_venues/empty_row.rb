# frozen_string_literal: true

class Views::EventVenues::EmptyRow < Views::Base
  def self.dom_id = "event-venues-empty-row"

  def view_template
    TableRow(id: self.class.dom_id) do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "7") do
        "No venues assigned yet."
      end
    end
  end
end
