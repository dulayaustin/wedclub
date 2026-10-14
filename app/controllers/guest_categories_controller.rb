class GuestCategoriesController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :set_guest_category, only: [ :edit, :update, :destroy ]
  before_action :require_turbo_frame, only: [ :new, :edit ]


  def new
    render_sheet_panel(frame_id: Views::GuestCategories::Form.frame_id(GuestCategory.new), content: form_view(GuestCategory.new))
  end

  def edit
    render_sheet_panel(frame_id: Views::GuestCategories::Form.frame_id(@guest_category), content: form_view(@guest_category))
  end

  def create
    @guest_category = current_event.guest_categories.new(guest_category_params)

    if @guest_category.save
      respond_with_created(@guest_category)
    else
      respond_with_form_error(@guest_category, alert: "Could not add guest category.")
    end
  end

  def update
    if @guest_category.update(guest_category_params)
      respond_with_updated(@guest_category)
    else
      respond_with_form_error(@guest_category, alert: "Could not update guest category.")
    end
  end

  def destroy
    @guest_category.destroy
    respond_with_destroyed(@guest_category)
  end

  private

  def set_guest_category
    @guest_category = current_event.guest_categories.find_by(id: params[:id])
    return if @guest_category

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to app_home, alert: "Guest category not found." }
    end
  end

  def respond_with_created(guest_category)
    notice = "Guest category added."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.remove(Views::GuestCategories::EmptyRow.dom_id),
          append_view(Views::GuestCategories::Body.table_body_dom_id,
            Views::GuestCategories::Row.new(guest_category: guest_category)),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_updated(guest_category)
    notice = "Guest category updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(
            Views::GuestCategories::Row.dom_id(guest_category),
            Views::GuestCategories::Row.new(guest_category: guest_category)
          ),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_destroyed(guest_category)
    notice = "Guest category deleted."

    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove(Views::GuestCategories::Row.dom_id(guest_category)) ]
        if current_event.guest_categories.empty?
          streams << append_view(Views::GuestCategories::Body.table_body_dom_id, Views::GuestCategories::EmptyRow.new)
        end
        streams << toast_stream(notice)
        render turbo_stream: streams
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_form_error(guest_category, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::GuestCategories::Form.dom_id(guest_category), form_view(guest_category)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to app_home, alert: alert }
    end
  end

  def sheet_frame_fallback_path = app_home

  def form_view(guest_category)
    Views::GuestCategories::Form.new(
      guest_category: guest_category,
      sheet_mode: true,
      form_id: Views::GuestCategories::Form.dom_id(guest_category)
    )
  end

  def guest_category_params
    params.expect(guest_category: [ :name ])
  end
end
