class EventSuppliers::ContractsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_event_supplier

  def update
    contract = contract_params[:contract]
    if contract.present? && @event_supplier.update(contract_params)
      respond_to do |format|
        format.turbo_stream do
          streams = [
            turbo_stream.replace("event-supplier-row-#{@event_supplier.id}",
              render_to_string(Views::EventSuppliers::Row.new(event_supplier: @event_supplier), layout: false)),
            turbo_stream.replace(Views::EventSuppliers::ShowHeader.dom_id(@event_supplier),
              render_to_string(Views::EventSuppliers::ShowHeader.new(event_supplier: @event_supplier), layout: false)),
            turbo_stream.replace("event-supplier-show-content-#{@event_supplier.id}",
              render_to_string(Views::EventSuppliers::ShowContent.new(event_supplier: @event_supplier), layout: false))
          ]
          if form_id.present?
            streams << turbo_stream.replace(Views::Shared::ContractAttachment.dom_id(form_id),
              render_to_string(Views::Shared::ContractAttachment.new(payable: @event_supplier, form_id: form_id), layout: false))
          end
          render turbo_stream: streams
        end
        format.html { redirect_to event_supplier_path(@event_supplier) }
      end
    else
      @event_supplier.errors.add(:contract, "Please choose a file to upload.") if contract.blank?
      respond_to do |format|
        format.turbo_stream do
          target = form_id.presence || "event-supplier-contract-form-#{@event_supplier.id}"
          render turbo_stream: turbo_stream.replace(target,
            render_to_string(Views::Shared::ContractForm.new(
              payable:      @event_supplier,
              parent_param: "event_supplier",
              form_url:     event_supplier_contract_path(@event_supplier),
              form_id:      target), layout: false)),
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
    params.expect(event_supplier: [ :contract ])
  end

  def form_id
    params[:form_id]
  end
end
