# frozen_string_literal: true

class Views::Guests::EmptyRow < Views::Base
  def view_template
    TableRow(id: "guests-empty-row") do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "6") do
        "No guests yet. Add your first guest!"
      end
    end
  end
end
