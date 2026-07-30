# frozen_string_literal: true

class Views::GuestCategories::Index < Views::Base
  def initialize(guest_categories:)
    @guest_categories = guest_categories
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new do
      render Views::GuestCategories::Body.new(guest_categories: @guest_categories)
    end
  end
end
