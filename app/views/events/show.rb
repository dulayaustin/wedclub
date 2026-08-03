# frozen_string_literal: true

class Views::Events::Show < Views::Base
  def initialize(event:, overview:)
    @event    = event
    @overview = overview
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(header: method(:render_header)) do
      render Views::Events::ShowContent.new(event: @event, overview: @overview)
    end
  end

  private

  def render_header
    render Views::Events::ShowHeader.new(event: @event)
  end
end
