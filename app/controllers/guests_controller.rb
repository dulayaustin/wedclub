class GuestsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_guest, only: [ :update, :destroy ]

  def index
    render Views::Guests::Index.new(guests: current_event.guests, categories: current_event.guest_categories)
  end

  def create
    guest = current_event.guests.new(guest_params)
    categories = current_event.guest_categories

    if guest.save
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.remove("guests-empty-row"),
            turbo_stream.append("guests-table-body",
              render_to_string(Views::Guests::GuestRow.new(guest: guest), layout: false)),
            turbo_stream.replace("guest-add-form",
              render_to_string(Views::Guests::Form.new(guest: Guest.new, categories: categories,
                sheet_mode: true, form_id: "guest-add-form"), layout: false))
          ]
        end
        format.html { redirect_to guests_path }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("guest-add-form",
            render_to_string(Views::Guests::Form.new(guest: guest, categories: categories,
              sheet_mode: true, form_id: "guest-add-form"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to guests_path, alert: "Could not add guest." }
      end
    end
  end

  def update
    if @guest.update(guest_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("guest-row-#{@guest.id}",
            render_to_string(Views::Guests::GuestRow.new(guest: @guest), layout: false))
        end
        format.html { redirect_to guests_path, notice: "Guest updated." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("guest-edit-form-#{@guest.id}",
            render_to_string(Views::Guests::Form.new(guest: @guest, categories: current_event.guest_categories,
              sheet_mode: true, form_id: "guest-edit-form-#{@guest.id}"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to guests_path, alert: "Could not update guest." }
      end
    end
  end

  def destroy
    @guest.destroy
    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove("guest-row-#{@guest.id}") ]
        if current_event.guests.empty?
          streams << turbo_stream.append("guests-table-body",
            render_to_string(Views::Guests::EmptyRow.new, layout: false))
        end
        render turbo_stream: streams
      end
      format.html { redirect_to guests_path, notice: "Guest deleted." }
    end
  end

  private

  def set_guest
    @guest = current_event.guests.find_by(id: params[:id])
    redirect_to guests_path, alert: "Guest not found." unless @guest
  end

  def guest_params
    permitted = params.expect(guest: [ :first_name, :last_name, :age_group, :guest_of, :guest_category_id ])
    cat_id = permitted[:guest_category_id]
    permitted.delete(:guest_category_id) if cat_id.present? && !current_event.guest_categories.exists?(cat_id.to_i)
    permitted
  end
end
