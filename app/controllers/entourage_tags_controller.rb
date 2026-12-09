class EntourageTagsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :set_entourage_tag, only: [ :edit, :update, :destroy ]
  before_action :require_turbo_frame, only: [ :new, :edit ]


  def new
    render_sheet_panel(frame_id: Views::EntourageTags::Form.frame_id(EntourageTag.new), content: form_view(EntourageTag.new))
  end

  def edit
    render_sheet_panel(frame_id: Views::EntourageTags::Form.frame_id(@entourage_tag), content: form_view(@entourage_tag))
  end

  def create
    @entourage_tag = current_event.entourage_tags.new(entourage_tag_params)

    if @entourage_tag.save
      respond_with_created(@entourage_tag)
    else
      respond_with_form_error(@entourage_tag, alert: "Could not add entourage tag.")
    end
  end

  def update
    if @entourage_tag.update(entourage_tag_params)
      respond_with_updated(@entourage_tag)
    else
      respond_with_form_error(@entourage_tag, alert: "Could not update entourage tag.")
    end
  end

  def destroy
    @entourage_tag.destroy
    respond_with_destroyed(@entourage_tag)
  end

  private

  def set_entourage_tag
    @entourage_tag = current_event.entourage_tags.find_by(id: params[:id])
    return if @entourage_tag

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to app_home, alert: "Entourage tag not found." }
    end
  end

  def respond_with_created(entourage_tag)
    notice = "Entourage tag added."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.remove(Views::EntourageTags::EmptyRow.dom_id),
          append_view(Views::EntourageTags::Body.table_body_dom_id,
            Views::EntourageTags::Row.new(entourage_tag: entourage_tag)),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_updated(entourage_tag)
    notice = "Entourage tag updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(
            Views::EntourageTags::Row.dom_id(entourage_tag),
            Views::EntourageTags::Row.new(entourage_tag: entourage_tag),
            method: :morph
          ),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_destroyed(entourage_tag)
    notice = "Entourage tag deleted."

    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove(Views::EntourageTags::Row.dom_id(entourage_tag)) ]
        if current_event.entourage_tags.empty?
          streams << append_view(Views::EntourageTags::Body.table_body_dom_id, Views::EntourageTags::EmptyRow.new)
        end
        streams << toast_stream(notice)
        render turbo_stream: streams
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_form_error(entourage_tag, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::EntourageTags::Form.dom_id(entourage_tag), form_view(entourage_tag)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to app_home, alert: alert }
    end
  end

  def sheet_frame_fallback_path = app_home

  def form_view(entourage_tag)
    Views::EntourageTags::Form.new(
      entourage_tag: entourage_tag,
      sheet_mode: true,
      form_id: Views::EntourageTags::Form.dom_id(entourage_tag)
    )
  end

  def entourage_tag_params
    params.expect(entourage_tag: [ :name ])
  end
end
