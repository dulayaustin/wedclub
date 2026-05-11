# frozen_string_literal: true

class Views::EventSuppliers::EmptyRow < Views::Base
  def view_template
    TableRow(id: "event-suppliers-empty-row") do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "5") do
        "No suppliers yet. Add your first supplier!"
      end
    end
  end
end
