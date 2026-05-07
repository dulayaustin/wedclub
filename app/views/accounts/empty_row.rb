# frozen_string_literal: true

class Views::Accounts::EmptyRow < Views::Base
  def view_template
    TableRow(id: "accounts-empty-row") do
      TableCell(class: "text-center text-muted-foreground py-8", colspan: "3") do
        "No accounts yet."
      end
    end
  end
end
