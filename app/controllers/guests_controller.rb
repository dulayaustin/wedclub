class GuestsController < ApplicationController
  ATTENDANCE_FILTERS = %w[all attended pending].freeze

  before_action :require_account
  before_action :require_event
  before_action :set_guest, only: [ :update, :destroy ]

  def index
    all_guests = current_event.guests
    guests = case attendance_filter
    when "attended" then all_guests.attended
    when "pending"  then all_guests.not_attended
    else all_guests
    end

    render Views::Guests::Index.new(
      guests: guests.includes(:guest_category),
      categories: current_event.guest_categories,
      attendance_filter: attendance_filter,
      attended_count: all_guests.attended.count,
      total_count: all_guests.count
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
            turbo_stream.append("guests-table-body",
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
            status: :unprocessable_entity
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

  def attendance_filter
    @attendance_filter ||= ATTENDANCE_FILTERS.include?(params[:attendance]) ? params[:attendance] : "all"
  end

  # Each count is replaced on its own so the active filter link keeps its styling —
  # a toggle request carries no attendance param to rebuild the bar from.
  def count_streams
    total = current_event.guests.count
    attended = current_event.guests.attended.count

    { "all" => total, "attended" => attended, "pending" => total - attended }.map do |filter, count|
      turbo_stream.replace("guest-count-#{filter}",
        render_to_string(Views::Guests::AttendanceCount.new(filter: filter, count: count), layout: false))
    end
  end

  def create_guest_params
    scrub_category(params.expect(guest: [ :first_name, :last_name, :age_group, :guest_of, :guest_category_id ]))
  end

  # Attendance is only assignable on update — it is toggled inline, never set at create time.
  def update_guest_params
    scrub_category(params.expect(guest: [ :first_name, :last_name, :age_group, :guest_of, :guest_category_id, :attended ]))
  end

  def scrub_category(permitted)
    cat_id = permitted[:guest_category_id]
    permitted.delete(:guest_category_id) if cat_id.present? && !current_event.guest_categories.exists?(cat_id.to_i)
    permitted
  end
end
