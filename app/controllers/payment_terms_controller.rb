class PaymentTermsController < ApplicationController
  include EventResourceScoped

  before_action :require_account
  before_action :require_event

  def create
    payable = find_event_resource
    return redirect_to(event_path(current_event), alert: "Payable not found.") if payable.nil?

    @payment_term = payable.payment_terms.new(payment_term_params)

    if @payment_term.save
      respond_with_refresh(payable)
    else
      respond_with_form_error(payable, alert: "Could not add payment term.")
    end
  end

  def update
    @payment_term = find_payment_term
    return redirect_to(event_path(current_event), alert: "Payment term not found.") if @payment_term.nil?

    if @payment_term.update(payment_term_params)
      respond_with_refresh(@payment_term.payable)
    else
      respond_with_form_error(@payment_term.payable, alert: "Could not update payment term.")
    end
  end

  def destroy
    @payment_term = find_payment_term
    return redirect_to(event_path(current_event), alert: "Payment term not found.") if @payment_term.nil?

    payable = @payment_term.payable
    @payment_term.destroy

    respond_with_refresh(payable)
  end

  private

  def find_payment_term
    term = PaymentTerm.find_by(id: params[:id])
    return nil unless term&.payable&.event_id == current_event.id
    term
  end

  def respond_with_refresh(payable)
    payable.reload

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.replace(
            Views::Shared::PaymentTermsList.dom_id(payable),
            render_to_string(Views::Shared::PaymentTermsList.new(payable: payable), layout: false)
          ),
          *event_resource_streams(payable)
        ]
      end
      format.html { redirect_to show_path_for(payable) }
    end
  end

  def respond_with_form_error(payable, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          Views::PaymentTerms::Form.dom_id(payable: payable, payment_term: @payment_term),
          render_to_string(
            Views::PaymentTerms::Form.new(payment_term: @payment_term, payable: payable),
            layout: false
          )
        ), status: :unprocessable_content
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
