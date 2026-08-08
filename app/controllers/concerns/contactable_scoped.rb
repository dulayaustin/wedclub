module ContactableScoped
  extend ActiveSupport::Concern

  private

  def find_contactable
    if params[:event_venue_id]
      current_event.event_venues.find_by(id: params[:event_venue_id])
    elsif params[:event_supplier_id]
      current_event.event_suppliers.find_by(id: params[:event_supplier_id])
    end
  end

  def show_path_for(contactable)
    case contactable
    when EventSupplier then event_supplier_path(contactable)
    when EventVenue    then event_venue_path(contactable)
    end
  end

  def show_content_stream(contactable)
    case contactable
    when EventSupplier
      turbo_stream.replace(
        Views::EventSuppliers::ShowContent.dom_id(contactable),
        render_to_string(Views::EventSuppliers::ShowContent.new(event_supplier: contactable), layout: false)
      )
    when EventVenue
      turbo_stream.replace(
        Views::EventVenues::ShowContent.dom_id(contactable),
        render_to_string(Views::EventVenues::ShowContent.new(event_venue: contactable), layout: false)
      )
    end
  end
end
