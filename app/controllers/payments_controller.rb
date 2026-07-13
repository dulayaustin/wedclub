class PaymentsController < ApplicationController
  before_action :require_account
  before_action :require_event

  def create
    parent = find_parent
    return redirect_to(event_path(current_event), alert: "Payable not found.") if parent.nil?

    @payment = parent.payments.new(payment_params)

    if @payment.save
      respond_to do |format|
        format.turbo_stream { render turbo_stream: streams_after_change(@payment.payable) }
        format.html         { redirect_to show_path_for(@payment.payable) }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            form_dom_id_for(parent),
            render_to_string(Views::Payments::Form.new(
              payment:      @payment,
              payable:      @payment.payable || payable_for(parent),
              payment_term: payment_term_for(parent, @payment),
              form_id:      form_dom_id_for(parent)
            ), layout: false)
          ), status: :unprocessable_entity
        end
        format.html { redirect_to show_path_for(@payment.payable || payable_for(parent)), alert: "Could not record payment." }
      end
    end
  end

  def update
    @payment = find_payment
    return redirect_to(event_path(current_event), alert: "Payment not found.") if @payment.nil?

    if @payment.update(payment_params.except(:amount))
      respond_to do |format|
        format.turbo_stream { render turbo_stream: streams_after_change(@payment.payable) }
        format.html         { redirect_to show_path_for(@payment.payable) }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "payment-edit-form-#{@payment.id}",
            render_to_string(Views::Payments::Form.new(
              payment:      @payment,
              payable:      @payment.payable,
              payment_term: @payment.payment_term,
              form_id:      "payment-edit-form-#{@payment.id}"
            ), layout: false)
          ), status: :unprocessable_entity
        end
        format.html { redirect_to show_path_for(@payment.payable), alert: "Could not update payment." }
      end
    end
  end

  def destroy
    @payment = find_payment
    return redirect_to(event_path(current_event), alert: "Payment not found.") if @payment.nil?

    payable = @payment.payable
    @payment.destroy

    respond_to do |format|
      format.turbo_stream { render turbo_stream: streams_after_change(payable) }
      format.html         { redirect_to show_path_for(payable) }
    end
  end

  private

  def find_parent
    if params[:event_supplier_id]
      current_event.event_suppliers.find_by(id: params[:event_supplier_id])
    elsif params[:event_venue_id]
      current_event.event_venues.find_by(id: params[:event_venue_id])
    elsif params[:payment_term_id]
      term = PaymentTerm.find_by(id: params[:payment_term_id])
      return nil unless term&.payable&.event_id == current_event.id
      term
    end
  end

  def find_payment
    payment = Payment.find_by(id: params[:id])
    return nil unless payment&.payable&.event_id == current_event.id
    payment
  end

  def payable_for(parent)
    parent.is_a?(PaymentTerm) ? parent.payable : parent
  end

  def payment_term_for(parent, payment)
    return parent if parent.is_a?(PaymentTerm)
    payment.payment_term
  end

  def form_dom_id_for(parent)
    case parent
    when PaymentTerm   then "payment-add-form-term-#{parent.id}"
    when EventSupplier then "payment-add-form-supplier-#{parent.id}"
    when EventVenue    then "payment-add-form-venue-#{parent.id}"
    end
  end

  def show_path_for(payable)
    case payable
    when EventSupplier then event_supplier_path(payable)
    when EventVenue    then event_venue_path(payable)
    end
  end

  def streams_after_change(payable)
    case payable
    when EventSupplier
      [ turbo_stream.replace(
        "event-supplier-show-content-#{payable.id}",
        render_to_string(Views::EventSuppliers::ShowContent.new(event_supplier: payable.reload), layout: false)
      ) ]
    when EventVenue
      [ turbo_stream.replace(
        "event-venue-show-content-#{payable.id}",
        render_to_string(Views::EventVenues::ShowContent.new(event_venue: payable.reload), layout: false)
      ) ]
    end
  end

  def payment_params
    permitted = params.expect(
      payment: [ :amount, :paid_at, :payment_method, :paid_by, :reference, :notes, :receipt ]
    )
    permitted.delete(:payment_method) if permitted[:payment_method].blank?
    permitted.delete(:paid_by)        if permitted[:paid_by].blank?
    permitted.delete(:reference)      if permitted[:reference].blank?
    permitted.delete(:notes)          if permitted[:notes].blank?
    permitted
  end
end
