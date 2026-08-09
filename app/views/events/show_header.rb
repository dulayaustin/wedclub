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
        Sheet do
          # Edit is the only action here, so a single responsive trigger beats a
          # mobile kebab menu — and rendering the form once keeps its field ids
          # (event_title, event_theme, …) unique in the DOM.
          SheetTrigger do
            # aria-label carries the name below the sm breakpoint, where the
            # visible label collapses and the button is icon-only.
            Button(class: "gap-1.5", aria: { label: "Edit" }) do
              heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
              span(class: "hidden sm:inline") { "Edit" }
            end
          end
          SheetContent(side: :right, class: "sm:max-w-lg") do
            SheetHeader do
              SheetTitle { "Edit Event" }
            end
            SheetMiddle do
              render Views::Events::Form.new(
                event:      @event,
                sheet_mode: true,
                form_id:    Views::Events::Form.dom_id(@event)
              )
            end
          end
        end
      end
    end
  end

  def self.dom_id(event) = "event-header-#{event.id}"

  private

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
