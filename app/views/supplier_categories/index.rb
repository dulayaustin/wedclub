# frozen_string_literal: true

class Views::SupplierCategories::Index < Views::Base
  def initialize(supplier_categories:)
    @supplier_categories = supplier_categories
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new do
      render Views::SupplierCategories::Body.new(supplier_categories: @supplier_categories)
    end
  end
end
