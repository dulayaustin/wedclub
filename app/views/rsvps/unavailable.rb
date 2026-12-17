# frozen_string_literal: true

class Views::Rsvps::Unavailable < Views::Base
  def view_template
    render Views::Rsvps::Page.new do
      render Views::Rsvps::Panel.new(content: Views::Rsvps::UnavailableMessage.new)
    end
  end
end
