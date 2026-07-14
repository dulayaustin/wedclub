class RemittancesController < ApplicationController
  before_action :require_account
  before_action :require_event

  def create
    parent = find_parent
    return redirect_to(event_path(current_event), alert: "Payable not found.") if parent.nil?

    @remittance = parent.remittances.new(remittance_params)

    if @remittance.save
      respond_to do |format|
        format.turbo_stream { render turbo_stream: streams_after_change(@remittance.payable) }
        format.html         { redirect_to show_path_for(@remittance.payable) }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            form_dom_id_for(parent),
            render_to_string(Views::Remittances::Form.new(
              remittance:   @remittance,
              payable:      @remittance.payable || payable_for(parent),
              payment_term: payment_term_for(parent, @remittance),
              form_id:      form_dom_id_for(parent)
            ), layout: false)
          ), status: :unprocessable_entity
        end
        format.html { redirect_to show_path_for(@remittance.payable || payable_for(parent)), alert: "Could not record payment." }
      end
    end
  end

  def update
    @remittance = find_remittance
    return redirect_to(event_path(current_event), alert: "Payment not found.") if @remittance.nil?

    if @remittance.update(remittance_params.except(:amount))
      respond_to do |format|
        format.turbo_stream { render turbo_stream: streams_after_change(@remittance.payable) }
        format.html         { redirect_to show_path_for(@remittance.payable) }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "remittance-edit-form-#{@remittance.id}",
            render_to_string(Views::Remittances::Form.new(
              remittance:   @remittance,
              payable:      @remittance.payable,
              payment_term: @remittance.payment_term,
              form_id:      "remittance-edit-form-#{@remittance.id}"
            ), layout: false)
          ), status: :unprocessable_entity
        end
        format.html { redirect_to show_path_for(@remittance.payable), alert: "Could not update payment." }
      end
    end
  end

  def destroy
    @remittance = find_remittance
    return redirect_to(event_path(current_event), alert: "Payment not found.") if @remittance.nil?

    payable = @remittance.payable
    @remittance.destroy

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

  def find_remittance
    remittance = Remittance.find_by(id: params[:id])
    return nil unless remittance&.payable&.event_id == current_event.id
    remittance
  end

  def payable_for(parent)
    parent.is_a?(PaymentTerm) ? parent.payable : parent
  end

  def payment_term_for(parent, remittance)
    return parent if parent.is_a?(PaymentTerm)
    remittance.payment_term
  end

  def form_dom_id_for(parent)
    case parent
    when PaymentTerm   then "remittance-add-form-term-#{parent.id}"
    when EventSupplier then "remittance-add-form-supplier-#{parent.id}"
    when EventVenue    then "remittance-add-form-venue-#{parent.id}"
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
