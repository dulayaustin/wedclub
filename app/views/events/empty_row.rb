# frozen_string_literal: true

class Views::Events::EmptyRow < Views::Base
  def self.dom_id = "events-empty-row"

  def view_template
    TableRow(id: self.class.dom_id) do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "4") do
        heroicon "calendar-days", variant: :outline, options: { class: "size-8 mx-auto mb-2" }
        plain empty_message
      end
    end
  end

  private

  def empty_message
    current_business_owner? ? "No events yet. Add your first one!" : "You haven't been assigned to an event yet."
  end
end
