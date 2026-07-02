class SupplierCategoriesController < ApplicationController
  before_action :require_account_owner, only: %i[create update destroy]
  before_action :set_supplier_category, only: [ :update, :destroy ]

  def index
    render Views::SupplierCategories::Index.new(
      supplier_categories: SupplierCategory.all
    )
  end

  def create
    supplier_category = SupplierCategory.new(supplier_category_params)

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
        format.html { redirect_to supplier_categories_path, notice: "Supplier category added." }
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
            status: :unprocessable_entity
        end
        format.html { redirect_to supplier_categories_path, alert: "Could not add supplier category." }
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
        format.html { redirect_to supplier_categories_path, notice: "Supplier category updated." }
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
            status: :unprocessable_entity
        end
        format.html { redirect_to supplier_categories_path, alert: "Could not update supplier category." }
      end
    end
  end

  def destroy
    @supplier_category.destroy
    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove("supplier-category-row-#{@supplier_category.id}") ]
        if SupplierCategory.none?
          streams << turbo_stream.append("supplier-categories-table-body",
            render_to_string(Views::SupplierCategories::EmptyRow.new, layout: false))
        end
        render turbo_stream: streams
      end
      format.html { redirect_to supplier_categories_path, notice: "Supplier category deleted." }
    end
  end

  private

  def set_supplier_category
    @supplier_category = SupplierCategory.find_by(id: params[:id])
    redirect_to supplier_categories_path, alert: "Supplier category not found." unless @supplier_category
  end

  def supplier_category_params
    permitted = params.expect(supplier_category: [ :name, :status ])
    permitted.delete(:status) if permitted[:status].blank?
    permitted
  end
end
