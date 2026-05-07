# frozen_string_literal: true

class Views::Venues::EmptyRow < Views::Base
  def view_template
    TableRow(id: "venues-empty-row") do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "5") do
        "No venues yet. Add your first venue!"
      end
    end
  end
end
