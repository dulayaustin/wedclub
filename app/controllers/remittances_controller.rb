class RemittancesController < ApplicationController
  include EventResourceScoped

  before_action :require_account
  before_action :require_event
  before_action :require_full_access

  def create
    payment_term = find_payment_term
    return redirect_to(event_path(current_event), alert: "Payment term not found.") if payment_term.nil?

    @remittance = payment_term.remittances.new(remittance_params)

    if @remittance.save
      respond_with_refresh(@remittance.payable, notice: "Payment recorded.")
    else
      respond_with_form_error(
        payable:      payment_term.payable,
        payment_term: payment_term,
        alert:        "Could not record payment."
      )
    end
  end

  def update
    @remittance = find_remittance
    return redirect_to(event_path(current_event), alert: "Payment not found.") if @remittance.nil?

    if @remittance.update(remittance_params.except(:amount))
      respond_with_refresh(@remittance.payable, notice: "Payment updated.")
    else
      respond_with_form_error(
        payable:      @remittance.payable,
        payment_term: @remittance.payment_term,
        alert:        "Could not update payment."
      )
    end
  end

  def destroy
    @remittance = find_remittance
    return redirect_to(event_path(current_event), alert: "Payment not found.") if @remittance.nil?

    payable = @remittance.payable
    @remittance.destroy

    respond_with_refresh(payable, notice: "Payment deleted.")
  end

  private

  def find_payment_term
    payment_term = PaymentTerm.find_by(id: params[:payment_term_id])
    return nil unless payment_term&.payable&.event_id == current_event.id
    payment_term
  end

  def find_remittance
    remittance = Remittance.find_by(id: params[:id])
    return nil unless remittance&.payable&.event_id == current_event.id
    remittance
  end

  def respond_with_refresh(payable, notice: nil)
    payable.reload

    respond_to do |format|
      format.turbo_stream do
        streams = event_resource_streams(payable)
        streams << toast_stream(notice) if notice.present?
        render turbo_stream: streams
      end
      format.html { redirect_to show_path_for(payable), notice: notice }
    end
  end

  def respond_with_form_error(payable:, payment_term:, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(
            Views::Remittances::Form.dom_id(
              remittance:   @remittance,
              payable:      payable,
              payment_term: payment_term
            ),
            Views::Remittances::Form.new(
              remittance:   @remittance,
              payable:      payable,
              payment_term: payment_term
            )
          ),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to show_path_for(payable), alert: alert }
    end
  end

  def remittance_params
    permitted = params.expect(
      remittance: [ :amount, :paid_at, :payment_method, :paid_by, :reference, :notes, :receipt ]
    )
    permitted.delete(:payment_method) if permitted[:payment_method].blank?
    permitted.delete(:paid_by)        if permitted[:paid_by].blank?
    permitted.delete(:reference)      if permitted[:reference].blank?
    permitted.delete(:notes)          if permitted[:notes].blank?
    permitted
  end
end
