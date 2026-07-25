# frozen_string_literal: true

class Views::Checklists::EmptyRow < Views::Base
  def view_template
    TableRow(id: "checklists-empty-row") do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "3") do
        heroicon "clipboard-document-check", variant: :outline, options: { class: "size-8 mx-auto mb-2" }
        plain "No checklists yet. Add your first one!"
      end
    end
  end
end
