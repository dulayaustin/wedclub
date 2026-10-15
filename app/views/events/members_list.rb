# frozen_string_literal: true

class Views::Events::MembersList < Views::Base
  def self.dom_id(event) = "event-members-#{event.id}"

  def self.frame_id(event) = "#{dom_id(event)}-frame"

  def initialize(event:, employees:, assigned_user_ids:)
    @event = event
    @employees = employees
    @assigned_user_ids = assigned_user_ids
  end

  def view_template
    div(id: self.class.dom_id(@event), class: "space-y-4") do
      Text(size: "2", weight: "muted") do
        "Assigned team members can see and work on #{@event.title}. You always see every event."
      end

      if @employees.any?
        div(class: "space-y-3") do
          @employees.each { |account_user| render_employee(account_user) }
        end
      else
        Text(size: "2", weight: "muted", class: "rounded-lg border border-dashed p-4 text-center") do
          "Invite team members from Settings › Members to assign them here."
        end
      end
    end
  end

  private

  def render_employee(account_user)
    user = account_user.user
    assigned = @assigned_user_ids.include?(user.id)

    div(class: "flex items-center gap-3 rounded-lg border bg-muted/30 p-3") do
      Avatar(size: :sm) do
        if user.avatar.attached?
          AvatarImage(src: rails_blob_path(user.avatar, disposition: :inline), alt: user.full_name)
        else
          AvatarFallback { user.initials }
        end
      end

      div(class: "min-w-0 flex-1") do
        div(class: "flex flex-wrap items-center gap-1") do
          span(class: "font-medium") { user.full_name }
          Badge(variant: :sky) { "Limited access" } if account_user.limited_access?
        end
        p(class: "text-sm text-muted-foreground break-words") { user.email }
      end

      assigned ? render_unassign_action(user) : render_assign_action(user)
    end
  end

  def render_assign_action(user)
    Form(action: event_members_path(@event), method: :post) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "event_member[user_id]", value: user.id)
      Button(type: :submit, variant: :primary, size: :sm, class: "shrink-0") { "Assign" }
    end
  end

  def render_unassign_action(user)
    Form(action: event_member_path(@event, user), method: :post) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "delete")
      Button(type: :submit, variant: :outline, size: :sm, class: "shrink-0") { "Remove" }
    end
  end
end
