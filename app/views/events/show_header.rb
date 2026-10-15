# frozen_string_literal: true

class Views::Events::ShowHeader < Views::Base
  def initialize(event:)
    @event = event
  end

  def view_template
    div(id: self.class.dom_id(@event), class: "flex items-start justify-between gap-3") do
      div(class: "flex flex-wrap items-center gap-3 min-w-0") do
        Heading(level: 1) { @event.title }
        # Theme isn't badged here — the Event Details card right below carries it.
        Badge(variant: countdown_variant) { countdown_label } if @event.event_date.present?
      end

      if current_account_owner?
        div(class: "flex shrink-0 items-center gap-2") do
          render_team_sheet if current_business_owner?
          render_edit_sheet
        end
      end
    end
  end

  def self.dom_id(event) = "event-header-#{event.id}"

  private

  def render_team_sheet
    render Views::Events::MembersSheet.new(event: @event) do
      SheetTrigger do
        Button(variant: :outline, class: "gap-1.5", aria: { label: "Team" }) do
          heroicon "user-group", variant: :outline, options: { class: "size-4" }
          span(class: "hidden sm:inline") { "Team" }
        end
      end
    end
  end

  def render_edit_sheet
    render Views::Shared::SheetFrame.new(
      frame_id: Views::Events::Form.frame_id(@event),
      src:      edit_event_path(@event),
      title:    "Edit Event"
    ) do
      SheetTrigger do
        Button(class: "gap-1.5", aria: { label: "Edit" }) do
          heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
          span(class: "hidden sm:inline") { "Edit" }
        end
      end
    end
  end

  # Time.zone is already the event's zone here (ApplicationController wraps every
  # request in around_action :use_event_time_zone).
  def days_until_event
    @days_until_event ||= (@event.event_date.in_time_zone(@event.time_zone).to_date - Time.zone.today).to_i
  end

  def countdown_label
    case days_until_event
    when 0     then "Today"
    when 1     then "Tomorrow"
    when 1..   then "In #{days_until_event} days"
    else            "#{days_until_event.abs} #{'day'.pluralize(days_until_event.abs)} ago"
    end
  end

  def countdown_variant
    if days_until_event.negative?
      :outline
    elsif days_until_event.zero?
      :success
    else
      # Not :secondary — that token renders near-white on the card background.
      :sky
    end
  end
end
