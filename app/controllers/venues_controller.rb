class VenuesController < ApplicationController
  before_action :require_account_owner, only: %i[create update destroy]
  before_action :set_venue, only: [ :update, :destroy ]

  def index
    render Views::Venues::Index.new(venues: Venue.includes(:address).order(:name))
  end

  def show
    @venue = Venue.includes(:address).find_by(id: params[:id])
    redirect_to venues_path, alert: "Venue not found." unless @venue
    render Views::Venues::Show.new(venue: @venue) if @venue
  end

  def create
    venue = Venue.new(venue_params)

    if venue.save
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.remove("venues-empty-row"),
            turbo_stream.append("venues-table-body",
              render_to_string(Views::Venues::Row.new(venue: venue), layout: false)),
            turbo_stream.replace("venue-add-form",
              render_to_string(Views::Venues::Form.new(venue: Venue.new,
                sheet_mode: true, form_id: "venue-add-form"), layout: false))
          ]
        end
        format.html { redirect_to venues_path, notice: "Venue added." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("venue-add-form",
            render_to_string(Views::Venues::Form.new(venue: venue,
              sheet_mode: true, form_id: "venue-add-form"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to venues_path, alert: "Could not add venue." }
      end
    end
  end

  def update
    if @venue.update(venue_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("venue-row-#{@venue.id}",
              render_to_string(Views::Venues::Row.new(venue: @venue), layout: false)),
            turbo_stream.replace("venue-show-content-#{@venue.id}",
              render_to_string(Views::Venues::ShowContent.new(venue: @venue), layout: false))
          ]
        end
        format.html { redirect_to venues_path, notice: "Venue updated." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("venue-edit-form-#{@venue.id}",
            render_to_string(Views::Venues::Form.new(venue: @venue,
              sheet_mode: true, form_id: "venue-edit-form-#{@venue.id}"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to venues_path, alert: "Could not update venue." }
      end
    end
  end

  def destroy
    @venue.destroy
    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove("venue-row-#{@venue.id}") ]
        if Venue.none?
          streams << turbo_stream.append("venues-table-body",
            render_to_string(Views::Venues::EmptyRow.new, layout: false))
        end
        render turbo_stream: streams
      end
      format.html { redirect_to venues_path, notice: "Venue deleted." }
    end
  end

  private

  def set_venue
    @venue = Venue.find_by(id: params[:id])
    redirect_to venues_path, alert: "Venue not found." unless @venue
  end

  def venue_params
    permitted = params.expect(venue: [ :name, :venue_type, :phone_number, :website, :notes,
      { address_attributes: [ :id, :line1, :line2, :city, :state, :country ] } ])
    permitted.delete(:venue_type) if permitted[:venue_type].blank?
    permitted
  end
end
