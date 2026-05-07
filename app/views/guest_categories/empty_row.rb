# frozen_string_literal: true

class Views::GuestCategories::EmptyRow < Views::Base
  def view_template
    TableRow(id: "guest-categories-empty-row") do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "2") do
        "No categories yet. Add your first category!"
      end
    end
  end
end
