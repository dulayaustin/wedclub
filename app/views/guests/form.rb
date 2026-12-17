# frozen_string_literal: true

class Views::Guests::Form < Views::Base
  def self.dom_id(guest) = guest.persisted? ? "guest-edit-form-#{guest.id}" : "guest-add-form"

  def self.frame_id(guest) = "#{dom_id(guest)}-frame"

  def self.version(guest)
    [ guest, guest.plus_one ].compact.filter_map { |record| record.updated_at_in_database&.utc&.iso8601(6) }.join("/")
  end

  def initialize(guest:, categories:, guest_groups:, sheet_mode: false, form_id: nil)
    @guest = guest
    @categories = categories
    @guest_groups = guest_groups
    @sheet_mode = sheet_mode
    @form_id = form_id
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "group/guest space-y-4" }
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

      FormField do
        FormFieldLabel(for: "guest_email") { "Email" }
        Input(id: "guest_email", type: :email, name: "guest[email]", value: @guest.email.to_s, autocomplete: "off")
        FormFieldError { @guest.errors[:email].first }
      end

      render Views::Shared::PhoneField.new(record: @guest, parent_param: "guest")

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
        FormFieldLabel { "Group" }
        Select do
          SelectInput(name: "guest[guest_group_id]", value: @guest.guest_group_id.to_s, id: "guest_group")
          SelectTrigger do
            SelectValue(placeholder: "No group", id: "guest_group") { @guest.guest_group&.name }
          end
          SelectContent(outlet_id: "guest_group") do
            SelectGroup do
              SelectItem(value: "") { "No group" }
              @guest_groups.each do |guest_group|
                SelectItem(value: guest_group.id.to_s) { guest_group.name }
              end
            end
          end
        end
        FormFieldError { @guest.errors[:guest_group].first }
      end

      FormField do
        div(class: "flex items-center justify-between gap-4") do
          FormFieldLabel(for: "guest_allow_plus_one") { "Allow Plus One" }
          Switch(
            id: "guest_allow_plus_one",
            name: "guest[allow_plus_one]",
            checked: @guest.allow_plus_one?,
            data: { plus_one_toggle: "" }
          )
        end
        FormFieldError { @guest.errors[:allow_plus_one].first }
      end

      render_plus_one_fields

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def render_plus_one_fields
    div(class: "hidden space-y-4 group-has-[[data-plus-one-toggle]:checked]/guest:block") do
      div(class: "grid grid-cols-2 gap-4") do
        plus_one_name_field(:first_name, "Plus One First Name")
        plus_one_name_field(:last_name, "Plus One Last Name")
      end

      FormField do
        FormFieldLabel { "Plus One RSVP" }
        Select do
          SelectInput(name: "guest[plus_one_rsvp_status]", value: @guest.plus_one_rsvp_status, id: "guest_plus_one_rsvp_status")
          SelectTrigger do
            SelectValue(placeholder: "No reply", id: "guest_plus_one_rsvp_status") { @guest.plus_one_rsvp_status.humanize }
          end
          SelectContent(outlet_id: "guest_plus_one_rsvp_status") do
            SelectGroup do
              Guest.plus_one_rsvp_statuses.each_key { |status| SelectItem(value: status) { status.humanize } }
            end
          end
        end
        FormFieldError { @guest.errors[:plus_one_rsvp_status].first }
      end
    end
  end

  def plus_one_name_field(attribute, label)
    FormField do
      FormFieldLabel(for: "guest_plus_one_#{attribute}") { label }
      Input(
        id: "guest_plus_one_#{attribute}",
        type: :text,
        name: "guest[plus_one_#{attribute}]",
        value: @guest.public_send(:"plus_one_#{attribute}").to_s
      )
      FormFieldError { @guest.errors[:"plus_one.#{attribute}"].first }
    end
  end

  def form_url     = @guest.persisted? ? guest_path(@guest) : guests_path
  def submit_label = @guest.persisted? ? "Update Guest" : "Add Guest"
end
