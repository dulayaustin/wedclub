# frozen_string_literal: true

class Views::Checklists::EmptyRow < Views::Base
  def self.dom_id = "checklists-empty-row"

  def view_template
    TableRow(id: self.class.dom_id) do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "3") do
        heroicon "clipboard-document-check", variant: :outline, options: { class: "size-8 mx-auto mb-2" }
        plain "No checklists yet. Add your first one!"
      end
    end
  end
end
