# frozen_string_literal: true

class Views::GuestGroups::PlaceholderRow < Views::Base
  def initialize(message:)
    @message = message
  end

  def view_template
    tr(data: { sortable_placeholder: "" }, class: "hidden only:table-row") do
      td(colspan: "10", class: "p-4 text-center text-sm italic text-muted-foreground") { @message }
    end
  end
end
