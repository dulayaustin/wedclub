class ContactPersonsController < ApplicationController
  include EventResourceScoped

  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :require_turbo_frame, only: [ :index ]

  def index
    contactable = find_event_resource
    return redirect_to(event_path(current_event), alert: "Record not found.") if contactable.nil?

    scope = Views::Shared::ContactPersonsList.scope_for(contactable)

    render_sheet_panel(
      frame_id: Views::Shared::ContactPersonsList.frame_id(contactable),
      content:  Views::Shared::ContactPersonsList.new(contactable: contactable, scope: scope)
    )
  end

  def create
    contactable = find_event_resource
    return redirect_to(event_path(current_event), alert: "Record not found.") if contactable.nil?

    @contact_person = contactable.contact_persons.new(contact_person_params)

    if @contact_person.save
      respond_with_refresh(contactable, notice: "Contact added.")
    else
      respond_with_form_error(contactable, alert: "Could not add contact.")
    end
  end

  def update
    @contact_person = find_contact_person
    return redirect_to(event_path(current_event), alert: "Contact not found.") if @contact_person.nil?

    if @contact_person.update(contact_person_params)
      respond_with_refresh(@contact_person.contactable, notice: "Contact updated.")
    else
      respond_with_form_error(@contact_person.contactable, alert: "Could not update contact.")
    end
  end

  def destroy
    @contact_person = find_contact_person
    return redirect_to(event_path(current_event), alert: "Contact not found.") if @contact_person.nil?

    contactable = @contact_person.contactable
    @contact_person.destroy

    respond_with_refresh(contactable, notice: "Contact deleted.")
  end

  private

  def find_contact_person
    person = ContactPerson.find_by(id: params[:id])
    return nil unless person&.contactable&.event_id == current_event.id
    person
  end

  def sheet_frame_fallback_path = event_path(current_event)

  def scope_for(contactable)
    Views::Shared::ContactPersonsList.scope_for(contactable, params[:scope])
  end

  def respond_with_refresh(contactable, notice: nil)
    contactable.reload
    scope = scope_for(contactable)

    respond_to do |format|
      format.turbo_stream do
        streams = [
          replace_view(
            Views::Shared::ContactPersonsList.dom_id(scope),
            Views::Shared::ContactPersonsList.new(contactable: contactable, scope: scope)
          ),
          *event_resource_streams(contactable)
        ]
        streams << toast_stream(notice) if notice.present?
        render turbo_stream: streams
      end
      format.html { redirect_to show_path_for(contactable), notice: notice }
    end
  end

  def respond_with_form_error(contactable, alert:)
    scope = scope_for(contactable)

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(
            Views::ContactPersons::Form.dom_id(scope: scope, contact_person: @contact_person),
            Views::ContactPersons::Form.new(
              contact_person: @contact_person,
              contactable:    contactable,
              scope:          scope
            )
          ),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to show_path_for(contactable), alert: alert }
    end
  end

  def contact_person_params
    params.expect(
      contact_person: [ :name, :role, :is_primary,
                        { contact_channels_attributes: [ [ :id, :_destroy, :channel_type, :value ] ] } ]
    )
  end
end
