# frozen_string_literal: true

class Views::Venues::Show < Views::Base
  def initialize(venue:)
    @venue = venue
  end

  def view_template
    render Views::Layouts::Sidebar::Account.new do
      render Views::Venues::ShowContent.new(venue: @venue)
    end
  end
end
