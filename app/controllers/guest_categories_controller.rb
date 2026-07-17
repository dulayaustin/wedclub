class GuestCategoriesController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_guest_category, only: [ :update, :destroy ]

  def index
    render Views::GuestCategories::Index.new(guest_categories: current_event.guest_categories.order(:name))
  end

  def create
    guest_category = current_event.guest_categories.new(guest_category_params)

    if guest_category.save
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.remove("guest-categories-empty-row"),
            turbo_stream.append("guest-categories-table-body",
              render_to_string(Views::GuestCategories::Row.new(guest_category: guest_category), layout: false)),
            turbo_stream.replace("guest-category-add-form",
              render_to_string(Views::GuestCategories::Form.new(guest_category: GuestCategory.new,
                sheet_mode: true, form_id: "guest-category-add-form"), layout: false))
          ]
        end
        format.html { redirect_to guest_categories_path, notice: "Guest category added." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("guest-category-add-form",
            render_to_string(Views::GuestCategories::Form.new(guest_category: guest_category,
              sheet_mode: true, form_id: "guest-category-add-form"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to guest_categories_path, alert: "Could not add guest category." }
      end
    end
  end

  def update
    if @guest_category.update(guest_category_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("guest-category-row-#{@guest_category.id}",
            render_to_string(Views::GuestCategories::Row.new(guest_category: @guest_category), layout: false))
        end
        format.html { redirect_to guest_categories_path, notice: "Guest category updated." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("guest-category-edit-form-#{@guest_category.id}",
            render_to_string(Views::GuestCategories::Form.new(guest_category: @guest_category,
              sheet_mode: true, form_id: "guest-category-edit-form-#{@guest_category.id}"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to guest_categories_path, alert: "Could not update guest category." }
      end
    end
  end

  def destroy
    @guest_category.destroy
    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove("guest-category-row-#{@guest_category.id}") ]
        if current_event.guest_categories.empty?
          streams << turbo_stream.append("guest-categories-table-body",
            render_to_string(Views::GuestCategories::EmptyRow.new, layout: false))
        end
        render turbo_stream: streams
      end
      format.html { redirect_to guest_categories_path, notice: "Guest category deleted." }
    end
  end

  private

  def guest_category_params
    params.expect(guest_category: [ :name ])
  end

  def set_guest_category
    @guest_category = current_event.guest_categories.find_by(id: params[:id])
    redirect_to guest_categories_path, alert: "Guest category not found." unless @guest_category
  end
end
