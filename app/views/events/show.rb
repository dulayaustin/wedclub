# frozen_string_literal: true

class Views::Events::Show < Views::Base
  def initialize(event:, overview:)
    @event    = event
    @overview = overview
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new do
      render Views::Events::ShowContent.new(event: @event, overview: @overview)
    end
  end
end
