class EventSuppliers::ContractsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :set_event_supplier
  before_action :require_turbo_frame, only: [ :index ]

  def index
    render_sheet_panel(
      frame_id: Views::Shared::ContractForm.frame_id(@event_supplier),
      content:  contract_form_view
    )
  end

  def create
    result = Attachments::Create.new(
      payable:         @event_supplier,
      attachment_name: :contracts,
      files:           contract_params[:contracts]
    ).call

    if result.success?
      respond_with_refresh(notice: "Contract saved.")
    else
      @event_supplier.errors.add(:contracts, result.error)
      respond_with_form_error(alert: "Could not update contract.")
    end
  end

  def destroy
    @event_supplier.contracts.attachments.find(params[:id]).purge
    @event_supplier.reload

    respond_with_refresh(notice: "Contract deleted.")
  end

  private

  def set_event_supplier
    @event_supplier = current_event.event_suppliers.find_by(id: params[:event_supplier_id])
    redirect_to event_suppliers_path, alert: "Supplier not found." unless @event_supplier
  end

  def sheet_frame_fallback_path = event_supplier_path(@event_supplier)

  def respond_with_refresh(notice: nil)
    respond_to do |format|
      format.turbo_stream do
        streams = success_streams
        streams << toast_stream(notice) if notice.present?
        render turbo_stream: streams
      end
      format.html { redirect_to event_supplier_path(@event_supplier), notice: notice }
    end
  end

  def respond_with_form_error(alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ form_error_stream, toast_stream(alert, variant: :error) ],
               status: :unprocessable_content
      end
      format.html { redirect_to event_supplier_path(@event_supplier), alert: alert }
    end
  end

  def success_streams
    streams = [
      replace_view(Views::EventSuppliers::Row.dom_id(@event_supplier),
        Views::EventSuppliers::Row.new(event_supplier: @event_supplier), method: :morph),
      replace_view(Views::EventSuppliers::ShowHeader.dom_id(@event_supplier),
        Views::EventSuppliers::ShowHeader.new(event_supplier: @event_supplier), method: :morph),
      replace_view(Views::EventSuppliers::ShowContent.dom_id(@event_supplier),
        Views::EventSuppliers::ShowContent.new(event_supplier: @event_supplier), method: :morph)
    ]
    if form_id.present?
      streams << replace_view(
        Views::Shared::AttachmentFields.dom_id(form_id),
        Views::Shared::AttachmentFields.new(payable: @event_supplier, parent_param: "event_supplier",
          attachment_name: :contracts, form_id: form_id)
      )
    end
    streams
  end

  def form_error_stream
    target = form_id.presence || Views::Shared::ContractForm.dom_id(@event_supplier)

    replace_view(target, contract_form_view(target))
  end

  def contract_form_view(form_id = Views::Shared::ContractForm.dom_id(@event_supplier))
    Views::Shared::ContractForm.new(
      payable:      @event_supplier,
      parent_param: "event_supplier",
      form_url:     event_supplier_contracts_path(@event_supplier),
      form_id:      form_id
    )
  end

  def contract_params
    params.expect(event_supplier: [ contracts: [] ])
  end

  def form_id
    params[:form_id]
  end
end
