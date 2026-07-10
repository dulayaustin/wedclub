class PaymentTermsController < ApplicationController
  before_action :require_account
  before_action :require_event

  def create
    payable = find_payable
    return redirect_to(event_path(current_event), alert: "Payable not found.") if payable.nil?

    @payment_term = payable.payment_terms.new(payment_term_params)
    @payment_term.position = (payable.payment_terms.maximum(:position) || -1) + 1

    if @payment_term.save
      respond_to do |format|
        format.turbo_stream { render turbo_stream: streams_after_change(payable) }
        format.html         { redirect_to show_path_for(payable) }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            new_form_dom_id(payable),
            render_to_string(Views::PaymentTerms::Form.new(
              payment_term: @payment_term,
              payable:      payable,
              form_id:      new_form_dom_id(payable)
            ), layout: false)
          ), status: :unprocessable_entity
        end
        format.html { redirect_to show_path_for(payable), alert: "Could not add payment term." }
      end
    end
  end

  def update
    @payment_term = find_payment_term
    return redirect_to(event_path(current_event), alert: "Payment term not found.") if @payment_term.nil?

    if @payment_term.update(payment_term_params)
      respond_to do |format|
        format.turbo_stream { render turbo_stream: streams_after_change(@payment_term.payable) }
        format.html         { redirect_to show_path_for(@payment_term.payable) }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "payment-term-form-#{@payment_term.id}",
            render_to_string(Views::PaymentTerms::Form.new(
              payment_term: @payment_term,
              payable:      @payment_term.payable,
              form_id:      "payment-term-form-#{@payment_term.id}"
            ), layout: false)
          ), status: :unprocessable_entity
        end
        format.html { redirect_to show_path_for(@payment_term.payable), alert: "Could not update payment term." }
      end
    end
  end

  def destroy
    @payment_term = find_payment_term
    return redirect_to(event_path(current_event), alert: "Payment term not found.") if @payment_term.nil?

    payable = @payment_term.payable
    @payment_term.destroy

    respond_to do |format|
      format.turbo_stream { render turbo_stream: streams_after_change(payable) }
      format.html         { redirect_to show_path_for(payable) }
    end
  end

  private

  def find_payable
    if params[:event_venue_id]
      current_event.event_venues.find_by(id: params[:event_venue_id])
    elsif params[:event_supplier_id]
      current_event.event_suppliers.find_by(id: params[:event_supplier_id])
    end
  end

  def find_payment_term
    term = PaymentTerm.find_by(id: params[:id])
    return nil unless term&.payable&.event_id == current_event.id
    term
  end

  def new_form_dom_id(payable)
    "payment-term-form-new-#{payable_kind(payable)}-#{payable.id}"
  end

  def payable_kind(payable)
    payable.is_a?(EventSupplier) ? "supplier" : "venue"
  end

  def streams_after_change(payable)
    payable.reload
    streams = [ turbo_stream.replace(
      "payment-terms-list-#{payable_kind(payable)}-#{payable.id}",
      render_to_string(Views::Shared::PaymentTermsList.new(payable: payable), layout: false)
    ) ]

    case payable
    when EventVenue
      streams << turbo_stream.replace("event-venue-show-content-#{payable.id}",
        render_to_string(Views::EventVenues::ShowContent.new(event_venue: payable), layout: false))
      streams << turbo_stream.replace("event-venue-row-#{payable.id}",
        render_to_string(Views::EventVenues::Row.new(event_venue: payable), layout: false))
    when EventSupplier
      streams << turbo_stream.replace("event-supplier-show-content-#{payable.id}",
        render_to_string(Views::EventSuppliers::ShowContent.new(event_supplier: payable), layout: false))
      streams << turbo_stream.replace("event-supplier-row-#{payable.id}",
        render_to_string(Views::EventSuppliers::Row.new(event_supplier: payable), layout: false))
    end

    streams
  end

  def show_path_for(payable)
    case payable
    when EventSupplier then event_supplier_path(payable)
    when EventVenue    then event_venue_path(payable)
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
