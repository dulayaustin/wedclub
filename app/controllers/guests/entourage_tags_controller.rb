class Guests::EntourageTagsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :set_guest
  before_action :require_turbo_frame, only: [ :show, :edit ]

  def show
    render_sheet_panel(frame_id: frame_id(@guest, placement), content: display_view(@guest, placement))
  end

  def edit
    render_sheet_panel(frame_id: frame_id(@guest, placement), content: form_view(@guest, placement))
  end

  def update
    if @guest.update(entourage_tag_ids: scoped_entourage_tag_ids)
      respond_with_updated(@guest)
    else
      respond_with_form_error(@guest, alert: "Could not update guest tags.")
    end
  end

  private

  def set_guest
    @guest = current_event.invited_guests.find_by(id: params[:guest_id])
    return if @guest

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to guests_path, alert: "Guest not found." }
    end
  end

  def sheet_frame_fallback_path = guests_path

  def respond_with_updated(guest)
    notice = "Guest tags updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ *display_streams(guest), toast_stream(notice) ]
      end
      format.html { redirect_to guests_path, notice: notice }
    end
  end

  def respond_with_form_error(guest, alert:)
    guest.reload

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(
            frame_id(guest, placement),
            Views::Guests::EntourageTagsFrame.new(guest: guest, placement: placement, content: form_view(guest, placement))
          ),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to guests_path, alert: alert }
    end
  end

  def display_streams(guest)
    Views::Guests::EntourageTagsForm::PLACEMENTS.map do |frame_placement|
      replace_view(frame_id(guest, frame_placement), Views::Guests::EntourageTagsFrame.new(guest: guest, placement: frame_placement))
    end
  end

  def form_view(guest, frame_placement)
    Views::Guests::EntourageTagsForm.new(
      guest:          guest,
      entourage_tags: current_event.entourage_tags.order(:id),
      placement:      frame_placement
    )
  end

  def display_view(guest, frame_placement)
    Views::Guests::EntourageTagsDisplay.new(guest: guest, placement: frame_placement)
  end

  def frame_id(guest, frame_placement) = Views::Guests::EntourageTagsForm.frame_id(guest, frame_placement)

  def placement = Views::Guests::EntourageTagsForm.placement_for(params[:placement])

  def scoped_entourage_tag_ids
    current_event.entourage_tags.where(id: entourage_tags_params[:entourage_tag_ids].compact_blank).pluck(:id)
  end

  def entourage_tags_params
    params.expect(guest: [ entourage_tag_ids: [] ])
  end
end
