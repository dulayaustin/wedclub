# frozen_string_literal: true

class Views::Shared::ContactPersonsSection < Views::Base
  def initialize(contactable:, parent_param:)
    @contactable  = contactable
    @parent_param = parent_param
  end

  def view_template
    div(
      class: "space-y-2",
      data:  {
        controller:                       "nested-form",
        nested_form_placeholder_value:    "__PERSON_INDEX__"
      }
    ) do
      Accordion do
        AccordionItem(open: expanded?, class: "border rounded-lg") do
          AccordionTrigger(class: "px-4 rounded-lg cursor-pointer hover:no-underline hover:bg-muted/50") do
            div(class: "flex items-center gap-3") do
              span(class: "text-sm font-medium") { "Contacts" }
              count = persons.size
              if count.positive?
                span(class: "text-xs text-muted-foreground") { count == 1 ? "1 person" : "#{count} people" }
              end
            end
            AccordionIcon()
          end

          AccordionContent do
            div(class: "space-y-2 px-4 pb-4") do
              div(class: "flex justify-end mt-2") do
                Button(
                  type:    :button,
                  variant: :outline,
                  size:    :sm,
                  class:   "gap-1.5 cursor-pointer",
                  data:    { action: "click->nested-form#add" }
                ) do
                  heroicon "plus", variant: :outline, options: { class: "size-4" }
                  plain "Add Contact Person"
                end
              end

              div(class: "space-y-3", data: { nested_form_target: "rows" }) do
                @contactable.contact_persons.each_with_index do |person, idx|
                  render Views::Shared::ContactPersonFields.new(
                    contact_person: person,
                    index:          idx,
                    parent_param:   @parent_param
                  )
                end
              end

              template(data: { nested_form_target: "template" }) do
                render Views::Shared::ContactPersonFields.new(
                  contact_person: ContactPerson.new.tap { |person| person.contact_channels.build },
                  index:          "__PERSON_INDEX__",
                  parent_param:   @parent_param
                )
              end
            end
          end
        end
      end
    end
  end

  private

  def persons
    @persons ||= @contactable.contact_persons.reject(&:marked_for_destruction?)
  end

  def expanded?
    persons.any?
  end
end
