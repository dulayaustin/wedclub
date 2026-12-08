class EventSuppliersController < ApplicationController
  include TableSortable

  sortable_table default: :created_at do
    {
      created_at: EventSupplier.arel_table[:created_at],
      name:       EventSupplier.arel_table[:name],
      category:   SupplierCategory.arel_table[:name],
      status:     EventSupplier.arel_table[:status],
      cost:       EventSupplier.arel_table[:actual_cost]
    }
  end

  before_action :require_account
  before_action :require_event
  before_action :require_full_access, only: [ :new, :edit, :create, :update, :destroy ]
  before_action :set_event_supplier, only: [ :show, :edit, :update, :destroy ]
  before_action :require_turbo_frame, only: [ :new, :edit ]

  def index
    render Views::EventSuppliers::Index.new(
      event_suppliers: sorted_event_suppliers,
      sort:            current_sort
    )
  end

  def new
    event_supplier = EventSupplier.new

    render_sheet_panel(
      frame_id: Views::EventSuppliers::Form.frame_id(event_supplier),
      content:  form_view(event_supplier)
    )
  end

  def show
    render Views::EventSuppliers::Show.new(event_supplier: @event_supplier)
  end

  def edit
    render_sheet_panel(
      frame_id: Views::EventSuppliers::Form.frame_id(@event_supplier),
      content:  form_view(@event_supplier)
    )
  end

  def create
    result = EventSuppliers::Create.new(
      event:  current_event,
      params: event_supplier_params
    ).call

    if result.success?
      respond_with_redirect(event_supplier_path(result.event_supplier), notice: "Supplier added.")
    else
      respond_with_form_error(result.event_supplier, alert: "Could not add supplier.")
    end
  end

  def update
    if @event_supplier.update(event_supplier_params)
      respond_with_updated(@event_supplier)
    else
      respond_with_form_error(@event_supplier, alert: "Could not update supplier.")
    end
  end

  def destroy
    @event_supplier.destroy

    if deleted_from_show_page?
      respond_with_redirect(index_path, notice: "Supplier deleted.")
    else
      respond_with_destroyed(@event_supplier)
    end
  end

  private

  def set_event_supplier
    @event_supplier = visible_event_suppliers.find_by(id: params[:id])
    redirect_to index_path, alert: "Supplier not found." unless @event_supplier
  end

  def sheet_frame_fallback_path = index_path

  def deleted_from_show_page? = params[:return_to] == "index"

  def respond_with_redirect(path, notice:)
    flash[:notice] = notice

    respond_to do |format|
      format.turbo_stream { render turbo_stream: redirect_stream(path) }
      format.html { redirect_to path }
    end
  end

  def respond_with_updated(event_supplier)
    notice = "Supplier updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::EventSuppliers::Row.dom_id(event_supplier),
            Views::EventSuppliers::Row.new(event_supplier: event_supplier), method: :morph),
          replace_view(Views::EventSuppliers::ShowHeader.dom_id(event_supplier),
            Views::EventSuppliers::ShowHeader.new(event_supplier: event_supplier), method: :morph),
          replace_view(Views::EventSuppliers::ShowContent.dom_id(event_supplier),
            Views::EventSuppliers::ShowContent.new(event_supplier: event_supplier), method: :morph),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to event_supplier_path(event_supplier), notice: notice }
    end
  end

  def respond_with_destroyed(event_supplier)
    notice = "Supplier deleted."

    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove(Views::EventSuppliers::Row.dom_id(event_supplier)) ]
        if current_event.event_suppliers.empty?
          streams << append_view(Views::EventSuppliers::Index.table_body_dom_id, Views::EventSuppliers::EmptyRow.new)
        end
        streams << toast_stream(notice)
        render turbo_stream: streams
      end
      format.html { redirect_to index_path, notice: notice }
    end
  end

  def respond_with_form_error(event_supplier, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(
            Views::EventSuppliers::Form.dom_id(event_supplier),
            form_view(event_supplier)
          ),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to failure_path_for(event_supplier), alert: alert }
    end
  end

  def failure_path_for(event_supplier)
    event_supplier.persisted? ? event_supplier_path(event_supplier) : index_path
  end

  def index_path
    event_suppliers_path(current_sort.to_query_params)
  end

  def sorted_event_suppliers
    visible_event_suppliers
      .left_joins(:supplier_category)
      .preload(:supplier_category, :payment_terms)
      .order(current_sort.clause, id: :desc)
  end

  def form_view(event_supplier)
    Views::EventSuppliers::Form.new(
      event_supplier:      event_supplier,
      supplier_categories: supplier_categories,
      sheet_mode:          true,
      form_id:             Views::EventSuppliers::Form.dom_id(event_supplier)
    )
  end

  def event_supplier_params
    permitted = params.expect(
      event_supplier: [
        :name, :supplier_category_id, :website, :actual_cost, :status, :booked_at, :notes
      ]
    )
    cat_id = permitted[:supplier_category_id]
    if cat_id.blank? || !current_event.supplier_categories.exists?(cat_id.to_i)
      permitted.delete(:supplier_category_id)
    end
    permitted.delete(:status) if permitted[:status].blank?
    permitted.delete(:actual_cost) if permitted[:actual_cost].blank?
    permitted.delete(:booked_at) if permitted[:booked_at].blank?
    permitted
  end

  def supplier_categories
    current_event.supplier_categories.order(:name)
  end
end
