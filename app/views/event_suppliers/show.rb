# frozen_string_literal: true

class Views::EventSuppliers::Show < Views::Base
  def initialize(event_supplier:)
    @event_supplier = event_supplier
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new do
      render Views::EventSuppliers::ShowContent.new(event_supplier: @event_supplier)
    end
  end
end
