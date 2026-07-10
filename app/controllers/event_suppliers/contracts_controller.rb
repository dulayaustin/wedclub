class EventSuppliers::ContractsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_event_supplier

  def update
    if @event_supplier.update(contract_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("event-supplier-row-#{@event_supplier.id}",
              render_to_string(Views::EventSuppliers::Row.new(event_supplier: @event_supplier), layout: false)),
            turbo_stream.replace("event-supplier-show-content-#{@event_supplier.id}",
              render_to_string(Views::EventSuppliers::ShowContent.new(event_supplier: @event_supplier), layout: false))
          ]
        end
        format.html { redirect_to event_supplier_path(@event_supplier) }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("event-supplier-contract-form-#{@event_supplier.id}",
            render_to_string(Views::Shared::ContractForm.new(
              payable:      @event_supplier,
              parent_param: "event_supplier",
              form_url:     event_supplier_contract_path(@event_supplier),
              form_id:      "event-supplier-contract-form-#{@event_supplier.id}"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to event_supplier_path(@event_supplier), alert: "Could not update contract." }
      end
    end
  end

  private

  def set_event_supplier
    @event_supplier = current_event.event_suppliers.find_by(id: params[:event_supplier_id])
    redirect_to event_suppliers_path, alert: "Supplier not found." unless @event_supplier
  end

  def contract_params
    params.expect(
      event_supplier: [
        :contract,
        { payment_terms_attributes: [ [ :id, :_destroy, :description, :amount_type, :amount_value, :percentage, :offset_value, :offset_unit, :offset_direction, :anchor, :due_date, :position ] ] }
      ]
    )
  end
end
