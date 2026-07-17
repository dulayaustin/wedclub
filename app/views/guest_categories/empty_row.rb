# frozen_string_literal: true

class Views::GuestCategories::EmptyRow < Views::Base
  def view_template
    TableRow(id: "guest-categories-empty-row") do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "3") do
        heroicon "tag", variant: :outline, options: { class: "size-8 mx-auto mb-2" }
        plain "No guest categories yet. Add your first category!"
      end
    end
  end
end
