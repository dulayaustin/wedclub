class EventSuppliersController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_event_supplier, only: [ :show, :update, :destroy ]

  def index
    render Views::EventSuppliers::Index.new(
      event_suppliers:     current_event.event_suppliers.includes(:supplier_category).order(:name),
      supplier_categories: supplier_categories
    )
  end

  def show
    render Views::EventSuppliers::Show.new(event_supplier: @event_supplier)
  end

  def create
    result = EventSuppliers::Create.new(
      event:  current_event,
      params: event_supplier_params
    ).call

    if result.success?
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.remove("event-suppliers-empty-row"),
            turbo_stream.append("event-suppliers-table-body",
              render_to_string(Views::EventSuppliers::Row.new(event_supplier: result.event_supplier), layout: false)),
            turbo_stream.replace("event-supplier-add-form",
              render_to_string(Views::EventSuppliers::Form.new(
                event_supplier:      EventSupplier.new,
                supplier_categories: supplier_categories,
                sheet_mode:          true,
                form_id:             "event-supplier-add-form"
              ), layout: false))
          ]
        end
        format.html { redirect_to event_suppliers_path }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("event-supplier-add-form",
            render_to_string(Views::EventSuppliers::Form.new(
              event_supplier:      result.event_supplier,
              supplier_categories: supplier_categories,
              sheet_mode:          true,
              form_id:             "event-supplier-add-form"
            ), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to event_suppliers_path, alert: "Could not add supplier." }
      end
    end
  end

  def update
    if @event_supplier.update(event_supplier_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("event-supplier-row-#{@event_supplier.id}",
              render_to_string(Views::EventSuppliers::Row.new(event_supplier: @event_supplier), layout: false)),
            turbo_stream.replace(Views::EventSuppliers::ShowHeader.dom_id(@event_supplier),
              render_to_string(Views::EventSuppliers::ShowHeader.new(event_supplier: @event_supplier), layout: false)),
            turbo_stream.replace("event-supplier-show-content-#{@event_supplier.id}",
              render_to_string(Views::EventSuppliers::ShowContent.new(event_supplier: @event_supplier), layout: false))
          ]
        end
        format.html { redirect_to event_supplier_path(@event_supplier) }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "event-supplier-edit-form-#{@event_supplier.id}",
            render_to_string(Views::EventSuppliers::Form.new(
              event_supplier:      @event_supplier,
              supplier_categories: supplier_categories,
              sheet_mode:          true,
              form_id:             "event-supplier-edit-form-#{@event_supplier.id}"
            ), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to event_supplier_path(@event_supplier), alert: "Could not update supplier." }
      end
    end
  end

  def destroy
    @event_supplier.destroy
    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove("event-supplier-row-#{@event_supplier.id}") ]
        if current_event.event_suppliers.empty?
          streams << turbo_stream.append("event-suppliers-table-body",
            render_to_string(Views::EventSuppliers::EmptyRow.new, layout: false))
        end
        render turbo_stream: streams
      end
      format.html { redirect_to event_suppliers_path }
    end
  end

  private

  def set_event_supplier
    @event_supplier = current_event.event_suppliers.find_by(id: params[:id])
    redirect_to event_suppliers_path, alert: "Supplier not found." unless @event_supplier
  end

  def event_supplier_params
    permitted = params.expect(
      event_supplier: [
        :name, :supplier_category_id, :website, :actual_cost, :status, :booked_at, :notes,
        { packages: [] },
        { contact_persons_attributes: [ [ :id, :_destroy, :name, :role, :is_primary, :position,
          { contact_channels_attributes: [ [ :id, :_destroy, :channel_type, :value, :position ] ] } ] ] }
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
