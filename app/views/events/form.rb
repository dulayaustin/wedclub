# frozen_string_literal: true

class Views::Events::Form < Views::Base
  def self.dom_id(event) = event.persisted? ? "event-edit-form-#{event.id}" : "event-add-form"

  def self.frame_id(event) = "#{dom_id(event)}-frame"

  def initialize(event:, sheet_mode: false, form_id: nil)
    @event = event
    @sheet_mode = sheet_mode
    @form_id = form_id
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @event.persisted?

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "event_title", required: true) { "Event Name" }
          Input(id: "event_title", type: :text, name: "event[title]", value: @event.title.to_s, required: true)
          FormFieldError { @event.errors[:title].first }
        end

        FormField do
          FormFieldLabel(for: "event_event_date") { "Event Date" }
          Input(
            id: "event_event_date",
            type: :date,
            name: "event[event_date]",
            value: @event.event_date&.in_time_zone(@event.time_zone)&.to_date&.to_s
          )
          FormFieldError { @event.errors[:event_date].first }
        end
      end

      render_theme_section

      FormField do
        FormFieldLabel(for: "event_hashtag") { "Hashtag" }
        Input(
          id: "event_hashtag",
          type: :text,
          name: "event[hashtag]",
          value: @event.hashtag.to_s,
          placeholder: "#SmithAndJones2026, #HappilyEverSmith"
        )
        FormFieldError { @event.errors[:hashtag].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def render_theme_section
    Accordion do
      AccordionItem(open: theme_expanded?, class: "border rounded-lg") do
        AccordionTrigger(class: "px-4 rounded-lg cursor-pointer hover:no-underline hover:bg-muted/50") do
          div(class: "flex items-center gap-3") do
            span(class: "text-sm font-medium") { "Theme" }
            render_theme_summary
          end
          AccordionIcon()
        end

        AccordionContent do
          div(class: "space-y-4 px-4 pb-4") do
            FormField do
              FormFieldLabel(for: "event_theme_description") { "Description" }
              Textarea(
                id:          "event_theme_description",
                name:        "event[theme_description]",
                rows:        3,
                placeholder: "Barong & Filipiniana attire"
              ) { @event.theme_description.to_s }
              FormFieldError { @event.errors[:theme_description].first }
            end

            render Views::Events::ThemePaletteField.new(event: @event)
          end
        end
      end
    end
  end

  def render_theme_summary
    theme_colors = @event.theme_color_list
    return if theme_colors.empty?

    span(class: "flex gap-1") do
      theme_colors.each do |theme_color|
        span(
          class: "size-4 rounded-full ring-1 ring-border",
          style: "background-color: #{theme_color.hex}",
          title: theme_color.name
        )
      end
    end
  end

  def theme_expanded?
    @event.theme_description.present? || @event.theme_colors.any? ||
      @event.errors.include?(:theme_description) || @event.errors.include?(:theme_colors)
  end

  def form_url     = @event.persisted? ? event_path(@event) : events_path
  def submit_label = @event.persisted? ? "Save Changes" : "Add Event"
end
