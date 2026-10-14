# frozen_string_literal: true

class Views::EventSuppliers::EmptyRow < Views::Base
  def self.dom_id = "event-suppliers-empty-row"

  def view_template
    TableRow(id: self.class.dom_id) do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "5") do
        limited_access? ? "No suppliers yet." : "No suppliers yet. Add your first supplier!"
      end
    end
  end
end
