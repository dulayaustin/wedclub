module EventResourceScoped
  extend ActiveSupport::Concern

  private

  def find_event_resource
    if params[:event_venue_id]
      current_event.event_venues.find_by(id: params[:event_venue_id])
    elsif params[:event_supplier_id]
      current_event.event_suppliers.find_by(id: params[:event_supplier_id])
    end
  end

  def show_path_for(event_resource)
    case event_resource
    when EventSupplier then event_supplier_path(event_resource)
    when EventVenue    then event_venue_path(event_resource)
    end
  end

  def event_resource_streams(event_resource)
    case event_resource
    when EventSupplier
      [
        turbo_stream.replace(
          Views::EventSuppliers::ShowContent.dom_id(event_resource),
          render_to_string(Views::EventSuppliers::ShowContent.new(event_supplier: event_resource), layout: false)
        ),
        turbo_stream.replace(
          Views::EventSuppliers::ShowHeader.dom_id(event_resource),
          render_to_string(Views::EventSuppliers::ShowHeader.new(event_supplier: event_resource), layout: false)
        ),
        turbo_stream.replace(
          Views::EventSuppliers::Row.dom_id(event_resource),
          render_to_string(Views::EventSuppliers::Row.new(event_supplier: event_resource), layout: false)
        )
      ]
    when EventVenue
      [
        turbo_stream.replace(
          Views::EventVenues::ShowContent.dom_id(event_resource),
          render_to_string(Views::EventVenues::ShowContent.new(event_venue: event_resource), layout: false)
        ),
        turbo_stream.replace(
          Views::EventVenues::ShowHeader.dom_id(event_resource),
          render_to_string(Views::EventVenues::ShowHeader.new(event_venue: event_resource), layout: false)
        ),
        turbo_stream.replace(
          Views::EventVenues::Row.dom_id(event_resource),
          render_to_string(Views::EventVenues::Row.new(event_venue: event_resource), layout: false)
        )
      ]
    else
      []
    end
  end
end
