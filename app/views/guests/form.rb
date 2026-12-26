# frozen_string_literal: true

class Views::Guests::Form < Views::Base
  def self.dom_id(guest) = guest.persisted? ? "guest-edit-form-#{guest.id}" : "guest-add-form"

  def self.frame_id(guest) = "#{dom_id(guest)}-frame"

  def self.version(guest)
    [ guest, guest.plus_one ].compact.filter_map { |record| record.updated_at_in_database&.utc&.iso8601(6) }.join("/")
  end

  def initialize(guest:, categories:, guest_groups:, sheet_mode: false, form_id: nil, group_locked: false)
    @guest = guest
    @categories = categories
    @guest_groups = guest_groups
    @sheet_mode = sheet_mode
    @form_id = form_id
    @group_locked = group_locked
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      if @guest.persisted?
        input(type: :hidden, name: "_method", value: "patch")
        input(type: :hidden, name: "loaded_version", value: self.class.version(@guest), autocomplete: "off")
      end

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "guest_first_name", required: true) { "First Name" }
          Input(
            id: "guest_first_name",
            type: :text,
            name: "guest[first_name]",
            value: @guest.first_name.to_s,
            placeholder: "Enter first name",
            required: true
          )
          FormFieldError { @guest.errors[:first_name].first }
        end

        FormField do
          FormFieldLabel(for: "guest_last_name", required: true) { "Last Name" }
          Input(
            id: "guest_last_name",
            type: :text,
            name: "guest[last_name]",
            value: @guest.last_name.to_s,
            placeholder: "Enter last name",
            required: true
          )
          FormFieldError { @guest.errors[:last_name].first }
        end
      end

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel { "Age Group" }
          Select do
            SelectInput(name: "guest[age_group]", value: @guest.age_group.to_s, id: "guest_age_group")
            SelectTrigger do
              SelectValue(placeholder: "Select age group", id: "guest_age_group") { @guest.age_group&.humanize }
            end
            SelectContent(outlet_id: "guest_age_group") do
              SelectGroup do
                Guest.age_groups.each_key do |group|
                  SelectItem(value: group) { group.humanize }
                end
              end
            end
          end
          FormFieldError { @guest.errors[:age_group].first }
        end

        FormField do
          FormFieldLabel { "Guest Of" }
          Select do
            SelectInput(name: "guest[guest_of]", value: @guest.guest_of.to_s, id: "guest_guest_of")
            SelectTrigger do
              SelectValue(placeholder: "Select guest of", id: "guest_guest_of") { @guest.guest_of&.humanize }
            end
            SelectContent(outlet_id: "guest_guest_of") do
              SelectGroup do
                Guest.guest_ofs.each_key do |side|
                  SelectItem(value: side) { side.humanize }
                end
              end
            end
          end
          FormFieldError { @guest.errors[:guest_of].first }
        end
      end

      FormField do
        FormFieldLabel { "Category" }
        Select do
          SelectInput(name: "guest[guest_category_id]", value: @guest.guest_category_id.to_s, id: "guest_category")
          SelectTrigger do
            SelectValue(placeholder: "Select a category", id: "guest_category") { @guest.guest_category&.name }
          end
          SelectContent(outlet_id: "guest_category") do
            SelectGroup do
              @categories.each do |category|
                SelectItem(value: category.id.to_s) { category.name }
              end
            end
          end
        end
        FormFieldError { @guest.errors[:guest_category].first }
      end

      FormField do
        FormFieldLabel(for: ("guest_group_name" if group_locked?)) { "Group" }
        group_locked? ? render_locked_group : render_group_combobox
        FormFieldError { @guest.errors[:guest_group].first }
      end

      FormField do
        div(class: "flex items-center gap-3") do
          div(class: "flex items-center gap-1.5") do
            FormFieldLabel(for: "guest_allow_plus_one") { "Allow Plus One" }
            plus_one_info_tooltip
          end
          Switch(
            id: "guest_allow_plus_one",
            name: "guest[allow_plus_one]",
            checked: @guest.allow_plus_one?
          )
        end
        FormFieldError { @guest.errors[:allow_plus_one].first }
      end

      render_additional_details

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def group_locked? = @group_locked && @guest.guest_group.present?

  def render_locked_group
    input(type: :hidden, name: "group_locked", value: "true", autocomplete: "off")
    input(type: :hidden, name: "guest[guest_group_id]", value: @guest.guest_group_id.to_s, autocomplete: "off")
    Input(id: "guest_group_name", type: :text, value: @guest.guest_group.name, readonly: true, class: "bg-muted text-muted-foreground")
  end

  def render_group_combobox
    Combobox(name: "guest[guest_group_id]") do
      ComboboxTrigger { ComboboxValue(placeholder: "No group") }
      ComboboxContent do
        ComboboxInput(placeholder: "Search groups...", show_trigger: false)
        ComboboxEmpty { "No group found." }
        ComboboxList do
          ComboboxItem(value: "", selected: @guest.guest_group_id.nil?) { "No group" }
          @guest_groups.each do |guest_group|
            ComboboxItem(value: guest_group.id.to_s, selected: @guest.guest_group_id == guest_group.id) { guest_group.name }
          end
        end
      end
    end
  end

  def render_additional_details
    Accordion do
      AccordionItem(open: additional_details_expanded?, class: "border rounded-lg") do
        AccordionTrigger(class: "px-4 items-center rounded-lg cursor-pointer hover:no-underline hover:bg-muted/50") do
          span(class: "text-sm font-medium") { "Additional Details" }
        end

        AccordionContent(class: "pb-0") do
          div(class: "space-y-4 px-4 pb-4") do
            FormField do
              FormFieldLabel(for: "guest_email") { "Email" }
              Input(id: "guest_email", type: :email, name: "guest[email]", value: @guest.email.to_s, autocomplete: "off")
              FormFieldError { @guest.errors[:email].first }
            end

            render Views::Shared::PhoneField.new(record: @guest, parent_param: "guest")
          end
        end
      end
    end
  end

  def additional_details_expanded?
    @guest.email.present? || @guest.phone.present? || @guest.errors.include?(:email) || @guest.errors.include?(:phone)
  end

  def form_url     = @guest.persisted? ? guest_path(@guest) : guests_path
  def submit_label = @guest.persisted? ? "Update Guest" : "Add Guest"

  def plus_one_info_tooltip
    explanation = "Lets this guest bring a companion. An extra seat is reserved for them, " \
                  "and they're asked for their companion's name when they RSVP."

    Tooltip do
      TooltipTrigger do
        button(type: :button, class: "flex cursor-help text-muted-foreground hover:text-foreground",
               aria: { label: "About plus ones: #{explanation}" }) do
          heroicon "information-circle", variant: :outline, options: { class: "size-4" }
        end
      end
      TooltipContent(class: "max-w-xs whitespace-normal text-xs") { explanation }
    end
  end
end
