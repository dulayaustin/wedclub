class PaymentTermsController < ApplicationController
  include EventResourceScoped

  before_action :require_account
  before_action :require_event
  before_action :require_full_access

  def create
    payable = find_event_resource
    return redirect_to(event_path(current_event), alert: "Payable not found.") if payable.nil?

    @payment_term = payable.payment_terms.new(payment_term_params)

    if @payment_term.save
      respond_with_refresh(payable, notice: "Payment term added.")
    else
      respond_with_form_error(payable, alert: "Could not add payment term.")
    end
  end

  def update
    @payment_term = find_payment_term
    return redirect_to(event_path(current_event), alert: "Payment term not found.") if @payment_term.nil?

    if @payment_term.update(payment_term_params)
      respond_with_refresh(@payment_term.payable, notice: "Payment term updated.")
    else
      respond_with_form_error(@payment_term.payable, alert: "Could not update payment term.")
    end
  end

  def destroy
    @payment_term = find_payment_term
    return redirect_to(event_path(current_event), alert: "Payment term not found.") if @payment_term.nil?

    payable = @payment_term.payable
    @payment_term.destroy

    respond_with_refresh(payable, notice: "Payment term deleted.")
  end

  private

  def find_payment_term
    term = PaymentTerm.find_by(id: params[:id])
    return nil unless term&.payable&.event_id == current_event.id
    term
  end

  def respond_with_refresh(payable, notice: nil)
    payable.reload

    respond_to do |format|
      format.turbo_stream do
        streams = [
          replace_view(
            Views::Shared::PaymentTermsList.dom_id(payable),
            Views::Shared::PaymentTermsList.new(payable: payable)
          ),
          *event_resource_streams(payable)
        ]
        streams << toast_stream(notice) if notice.present?
        render turbo_stream: streams
      end
      format.html { redirect_to show_path_for(payable), notice: notice }
    end
  end

  def respond_with_form_error(payable, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(
            Views::PaymentTerms::Form.dom_id(payable: payable, payment_term: @payment_term),
            Views::PaymentTerms::Form.new(payment_term: @payment_term, payable: payable)
          ),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to show_path_for(payable), alert: alert }
    end
  end

  def payment_term_params
    permitted = params.expect(
      payment_term: [ :description, :amount_type, :amount_value, :percentage,
                      :offset_value, :offset_unit, :offset_direction, :anchor, :due_date ]
    )
    permitted.delete(:due_date) if permitted[:due_date].blank?
    permitted
  end
end
