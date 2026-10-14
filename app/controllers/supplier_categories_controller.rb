class SupplierCategoriesController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :set_supplier_category, only: [ :edit, :update, :destroy ]
  before_action :require_turbo_frame, only: [ :new, :edit ]


  def new
    render_sheet_panel(frame_id: Views::SupplierCategories::Form.frame_id(SupplierCategory.new), content: form_view(SupplierCategory.new))
  end

  def edit
    render_sheet_panel(frame_id: Views::SupplierCategories::Form.frame_id(@supplier_category), content: form_view(@supplier_category))
  end

  def create
    @supplier_category = current_event.supplier_categories.new(supplier_category_params)

    if @supplier_category.save
      respond_with_created(@supplier_category)
    else
      respond_with_form_error(@supplier_category, alert: "Could not add supplier category.")
    end
  end

  def update
    if @supplier_category.update(supplier_category_params)
      respond_with_updated(@supplier_category)
    else
      respond_with_form_error(@supplier_category, alert: "Could not update supplier category.")
    end
  end

  def destroy
    @supplier_category.destroy
    respond_with_destroyed(@supplier_category)
  end

  private

  def set_supplier_category
    @supplier_category = current_event.supplier_categories.find_by(id: params[:id])
    return if @supplier_category

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to app_home, alert: "Supplier category not found." }
    end
  end

  def respond_with_created(supplier_category)
    notice = "Supplier category added."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.remove(Views::SupplierCategories::EmptyRow.dom_id),
          append_view(Views::SupplierCategories::Body.table_body_dom_id,
            Views::SupplierCategories::Row.new(supplier_category: supplier_category)),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_updated(supplier_category)
    notice = "Supplier category updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(
            Views::SupplierCategories::Row.dom_id(supplier_category),
            Views::SupplierCategories::Row.new(supplier_category: supplier_category)
          ),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_destroyed(supplier_category)
    notice = "Supplier category deleted."

    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove(Views::SupplierCategories::Row.dom_id(supplier_category)) ]
        if current_event.supplier_categories.empty?
          streams << append_view(Views::SupplierCategories::Body.table_body_dom_id,
            Views::SupplierCategories::EmptyRow.new)
        end
        streams << toast_stream(notice)
        render turbo_stream: streams
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_form_error(supplier_category, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(
            Views::SupplierCategories::Form.dom_id(supplier_category),
            form_view(supplier_category)
          ),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to app_home, alert: alert }
    end
  end

  def sheet_frame_fallback_path = app_home

  def form_view(supplier_category)
    Views::SupplierCategories::Form.new(
      supplier_category: supplier_category,
      sheet_mode: true,
      form_id: Views::SupplierCategories::Form.dom_id(supplier_category)
    )
  end

  def supplier_category_params
    params.expect(supplier_category: [ :name ])
  end
end
