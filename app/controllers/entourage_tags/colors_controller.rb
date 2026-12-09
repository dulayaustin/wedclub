class EntourageTags::ColorsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :set_entourage_tag
  before_action :require_turbo_frame, only: [ :edit ]

  def edit
    render_sheet_panel(
      frame_id: Views::EntourageTags::ColorForm.frame_id(@entourage_tag),
      content:  color_form_view(@entourage_tag)
    )
  end

  def update
    if @entourage_tag.update(color_params)
      respond_with_updated(@entourage_tag)
    else
      respond_with_form_error(@entourage_tag, alert: "Could not update tag color.")
    end
  end

  private

  def set_entourage_tag
    @entourage_tag = current_event.entourage_tags.find_by(id: params[:entourage_tag_id])
    return if @entourage_tag

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to app_home, alert: "Entourage tag not found." }
    end
  end

  def sheet_frame_fallback_path = app_home

  def respond_with_updated(entourage_tag)
    notice = "Tag color updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::EntourageTags::Row.dom_id(entourage_tag), Views::EntourageTags::Row.new(entourage_tag: entourage_tag), method: :morph),
          replace_view(Views::EntourageTags::ColorPreview.dom_id(entourage_tag), Views::EntourageTags::ColorPreview.new(entourage_tag: entourage_tag)),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_form_error(entourage_tag, alert:)
    entourage_tag.restore_attributes([ :color ])

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::EntourageTags::ColorForm.dom_id(entourage_tag), color_form_view(entourage_tag)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to app_home, alert: alert }
    end
  end

  def color_form_view(entourage_tag)
    Views::EntourageTags::ColorForm.new(entourage_tag: entourage_tag, palette: EntourageTag.color_options_for(current_event))
  end

  def color_params
    params.expect(entourage_tag: [ :color ])
  end
end
