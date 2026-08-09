class SupplierCategoriesController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_supplier_category, only: [ :update, :destroy ]


  def create
    supplier_category = current_event.supplier_categories.new(supplier_category_params)

    if supplier_category.save
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.remove("supplier-categories-empty-row"),
            turbo_stream.append("supplier-categories-table-body",
              render_to_string(
                Views::SupplierCategories::Row.new(supplier_category: supplier_category),
                layout: false
              )),
            turbo_stream.replace("supplier-category-add-form",
              render_to_string(
                Views::SupplierCategories::Form.new(
                  supplier_category: SupplierCategory.new,
                  sheet_mode: true,
                  form_id: "supplier-category-add-form"
                ),
                layout: false
              ))
          ]
        end
        format.html { redirect_to app_home, notice: "Supplier category added." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("supplier-category-add-form",
            render_to_string(
              Views::SupplierCategories::Form.new(
                supplier_category: supplier_category,
                sheet_mode: true,
                form_id: "supplier-category-add-form"
              ),
              layout: false
            )),
            status: :unprocessable_content
        end
        format.html { redirect_to app_home, alert: "Could not add supplier category." }
      end
    end
  end

  def update
    if @supplier_category.update(supplier_category_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "supplier-category-row-#{@supplier_category.id}",
            render_to_string(
              Views::SupplierCategories::Row.new(supplier_category: @supplier_category),
              layout: false
            ))
        end
        format.html { redirect_to app_home, notice: "Supplier category updated." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "supplier-category-edit-form-#{@supplier_category.id}",
            render_to_string(
              Views::SupplierCategories::Form.new(
                supplier_category: @supplier_category,
                sheet_mode: true,
                form_id: "supplier-category-edit-form-#{@supplier_category.id}"
              ),
              layout: false
            )),
            status: :unprocessable_content
        end
        format.html { redirect_to app_home, alert: "Could not update supplier category." }
      end
    end
  end

  def destroy
    @supplier_category.destroy
    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove("supplier-category-row-#{@supplier_category.id}") ]
        if current_event.supplier_categories.empty?
          streams << turbo_stream.append("supplier-categories-table-body",
            render_to_string(Views::SupplierCategories::EmptyRow.new, layout: false))
        end
        render turbo_stream: streams
      end
      format.html { redirect_to app_home, notice: "Supplier category deleted." }
    end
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

  def supplier_category_params
    params.expect(supplier_category: [ :name ])
  end
end
