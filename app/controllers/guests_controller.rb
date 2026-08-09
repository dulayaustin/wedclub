class GuestsController < ApplicationController
  RSVP_FILTERS = %w[all attending declined no_reply].freeze

  before_action :require_account
  before_action :require_event
  before_action :set_guest, only: [ :update, :destroy ]

  def index
    all_guests = current_event.guests.order(created_at: :desc)
    guests = case rsvp_filter
    when "attending" then all_guests.rsvp_attending
    when "declined"  then all_guests.rsvp_declined
    when "no_reply"  then all_guests.rsvp_no_reply
    else all_guests
    end

    render Views::Guests::Index.new(
      guests: guests.includes(:guest_category),
      categories: current_event.guest_categories,
      rsvp_filter: rsvp_filter,
      rsvp_counts: rsvp_counts
    )
  end

  def create
    guest = current_event.guests.new(create_guest_params)
    categories = current_event.guest_categories

    if guest.save
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.remove("guests-empty-row"),
            turbo_stream.prepend("guests-table-body",
              render_to_string(Views::Guests::Row.new(guest: guest), layout: false)),
            turbo_stream.replace("guest-add-form",
              render_to_string(Views::Guests::Form.new(guest: Guest.new, categories: categories,
                sheet_mode: true, form_id: "guest-add-form"), layout: false)),
            *count_streams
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
            status: :unprocessable_content
        end
        format.html { redirect_to guests_path, alert: "Could not add guest." }
      end
    end
  end

  def update
    if @guest.update(update_guest_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("guest-row-#{@guest.id}",
              render_to_string(Views::Guests::Row.new(guest: @guest), layout: false)),
            *count_streams
          ]
        end
        format.html { redirect_to guests_path, notice: "Guest updated." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("guest-edit-form-#{@guest.id}",
            render_to_string(Views::Guests::Form.new(guest: @guest, categories: current_event.guest_categories,
              sheet_mode: true, form_id: "guest-edit-form-#{@guest.id}"), layout: false)),
            status: :unprocessable_content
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
        streams.concat(count_streams)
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

  def rsvp_filter
    @rsvp_filter ||= RSVP_FILTERS.include?(params[:rsvp]) ? params[:rsvp] : "all"
  end

  def rsvp_counts
    counts = current_event.guests.group(:rsvp_status).count

    {
      "all" => counts.values.sum,
      "attending" => counts.fetch("attending", 0),
      "declined" => counts.fetch("declined", 0),
      "no_reply" => counts.fetch("no_reply", 0)
    }
  end

  # Each count is replaced on its own so the active filter link keeps its styling —
  # an RSVP change carries no rsvp param to rebuild the bar from.
  def count_streams
    rsvp_counts.map do |filter, count|
      turbo_stream.replace("guest-count-#{filter}",
        render_to_string(Views::Guests::RsvpCount.new(filter: filter, count: count), layout: false))
    end
  end

  def create_guest_params
    scrub_category(params.expect(guest: [ :first_name, :last_name, :age_group, :guest_of, :guest_category_id ]))
  end

  # RSVP is only assignable on update — it is set from the inline control, never at create time.
  def update_guest_params
    scrub_rsvp_status(
      scrub_category(params.expect(guest: [ :first_name, :last_name, :age_group, :guest_of, :guest_category_id, :rsvp_status ]))
    )
  end

  def scrub_category(permitted)
    cat_id = permitted[:guest_category_id]
    permitted.delete(:guest_category_id) if cat_id.present? && !current_event.guest_categories.exists?(cat_id.to_i)
    permitted
  end

  # An unknown enum value would raise on assignment, so drop it rather than 500.
  def scrub_rsvp_status(permitted)
    status = permitted[:rsvp_status]
    permitted.delete(:rsvp_status) if status.present? && !Guest.rsvp_statuses.key?(status)
    permitted
  end
end
