class Events::MembersController < ApplicationController
  before_action :require_account
  before_action :require_business_owner
  before_action :set_event
  before_action :set_employee, only: :create
  before_action :set_event_member, only: :destroy
  before_action :require_turbo_frame, only: :index

  def index
    render_sheet_panel(frame_id: Views::Events::MembersList.frame_id(@event), content: members_list_view(@event))
  end

  def create
    event_member = @event.event_members.new(user: @employee)

    if event_member.save
      respond_with_refresh(@event, notice: "#{@employee.full_name} assigned to #{@event.title}.")
    else
      respond_with_refresh_error(@event, alert: "Could not assign team member.")
    end
  end

  def destroy
    @event_member.destroy
    respond_with_refresh(@event, notice: "#{@event_member.user.full_name} removed from #{@event.title}.")
  end

  private

  def set_event
    @event = current_account.events.find_by(id: params[:event_id])
    return if @event

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to events_path, alert: "Event not found." }
    end
  end

  def set_employee
    @employee = current_account.account_users.where(owner: false).find_by(user_id: member_params[:user_id])&.user
    respond_with_refresh_error(@event, alert: "Team member not found.") unless @employee
  end

  def set_event_member
    @event_member = @event.event_members.includes(:user).find_by(user_id: params[:id])
    respond_with_refresh_error(@event, alert: "Team member not found.") unless @event_member
  end

  def sheet_frame_fallback_path = events_path

  def respond_with_refresh(event, notice:)
    respond_to do |format|
      format.turbo_stream { render turbo_stream: [ *event_team_streams(event), toast_stream(notice) ] }
      format.html { redirect_to events_path, notice: notice }
    end
  end

  def respond_with_refresh_error(event, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ *event_team_streams(event), toast_stream(alert, variant: :error) ],
               status: :unprocessable_content
      end
      format.html { redirect_to events_path, alert: alert }
    end
  end

  def event_team_streams(event)
    event.reload

    [
      replace_view(Views::Events::MembersList.dom_id(event), members_list_view(event)),
      replace_view(Views::Events::Row.dom_id(event), Views::Events::Row.new(event: event))
    ]
  end

  def members_list_view(event)
    Views::Events::MembersList.new(
      event:             event,
      employees:         current_account.account_users.where(owner: false).includes(user: { avatar_attachment: :blob }).order(:created_at),
      assigned_user_ids: event.event_members.pluck(:user_id)
    )
  end

  def member_params
    params.expect(event_member: [ :user_id ])
  end
end
