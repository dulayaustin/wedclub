# frozen_string_literal: true

class Views::Shared::ContactPersonsList < Views::Base
  def self.scope_for(contactable, scope = nil)
    scope.presence || "#{contactable.is_a?(EventSupplier) ? 'supplier' : 'venue'}-#{contactable.id}"
  end

  def self.dom_id(scope) = "#{scope}-list"

  def self.frame_id(contactable) = "#{scope_for(contactable)}-frame"

  def initialize(contactable:, scope:)
    @contactable = contactable
    @scope       = scope
    @persons     = contactable.contact_persons.includes(:contact_channels).to_a
  end

  def view_template
    Card(id: self.class.dom_id(@scope), class: "space-y-3 p-4") do
      div(class: "flex items-center justify-between gap-3") do
        span(class: "text-xs text-muted-foreground") do
          @persons.size == 1 ? "1 person" : "#{@persons.size} people"
        end
        render_add_dialog
      end

      if @persons.any?
        div(class: "space-y-2") do
          @persons.each { |person| render_person_row(person) }
        end
      else
        p(class: "text-sm text-muted-foreground") { "No contacts yet." }
      end
    end
  end

  private

  def render_person_row(person)
    Card(class: "flex items-start justify-between gap-3 shadow-none bg-muted/30 p-3") do
      div(class: "space-y-1 min-w-0") do
        div(class: "flex flex-wrap items-center gap-2") do
          span(class: "text-sm font-medium") { person.name }
          Badge(variant: :outline) { person.role } if person.role.present?
          Badge(variant: :success) { "Primary" } if person.is_primary?
        end

        channels = person.contact_channels
        if channels.any?
          div(class: "space-y-0.5") do
            channels.each do |channel|
              p(class: "text-xs text-muted-foreground") do
                plain "#{channel.channel_type.humanize}: #{channel.value}"
              end
            end
          end
        else
          p(class: "text-xs text-muted-foreground") { "No channels" }
        end
      end

      div(class: "flex items-start gap-1 shrink-0") do
        render_edit_dialog(person)
        render_delete_dialog(person)
      end
    end
  end

  def render_add_dialog
    Dialog do
      DialogTrigger do
        Button(
          type:    :button,
          variant: :outline,
          size:    :sm,
          class:   "gap-1.5"
        ) do
          heroicon "plus", variant: :outline, options: { class: "size-4" }
          plain "Add Contact Person"
        end
      end
      DialogContent do
        DialogHeader do
          DialogTitle { "Add Contact Person" }
        end
        DialogMiddle do
          render Views::Shared::LazyDialogBody.new do
            render Views::ContactPersons::Form.new(
              contact_person: ContactPerson.new,
              contactable:    @contactable,
              scope:          @scope
            )
          end
        end
      end
    end
  end

  def render_edit_dialog(person)
    Dialog do
      DialogTrigger do
        Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Edit contact person" }) do
          heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
        end
      end
      DialogContent do
        DialogHeader do
          DialogTitle { "Edit Contact Person" }
        end
        DialogMiddle do
          render Views::Shared::LazyDialogBody.new do
            render Views::ContactPersons::Form.new(
              contact_person: person,
              contactable:    @contactable,
              scope:          @scope
            )
          end
        end
      end
    end
  end

  def render_delete_dialog(person)
    AlertDialog do
      AlertDialogTrigger do
        Button(variant: :ghost, size: :sm, icon: true, class: "text-destructive hover:text-destructive", aria: { label: "Delete contact person" }) do
          heroicon "trash", variant: :outline, options: { class: "size-4" }
        end
      end
      AlertDialogContent do
        AlertDialogHeader do
          AlertDialogTitle { "Delete contact person?" }
          AlertDialogDescription do
            plain "This will permanently delete #{person.name} and their channels."
          end
        end
        AlertDialogFooter do
          AlertDialogCancel(size: :sm) { "Cancel" }
          Form(
            action: contact_person_path(person),
            method: :post,
            data:   { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }
          ) do
            input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
            input(type: :hidden, name: "_method", value: "delete")
            input(type: :hidden, name: "scope", value: @scope)
            Button(type: :submit, variant: :destructive, size: :sm) { "Delete" }
          end
        end
      end
    end
  end
end
