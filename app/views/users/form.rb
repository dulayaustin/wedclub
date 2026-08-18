# frozen_string_literal: true

class Views::Users::Form < Views::Base
  def self.dom_id = "profile-settings-form"

  def self.frame_id = "#{dom_id}-frame"

  def initialize(user:, form_id: nil)
    @user = user
    @form_id = form_id
  end

  def view_template
    form_attrs = {
      action: profile_path,
      method: :post,
      enctype: "multipart/form-data",
      class: "space-y-4",
      data: { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" }
    }
    form_attrs[:id] = @form_id if @form_id

    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      div(class: "grid grid-cols-1 gap-4 sm:grid-cols-2") do
        FormField do
          FormFieldLabel(for: "user_first_name", required: true) { "First Name" }
          Input(
            id: "user_first_name",
            type: :text,
            name: "user[first_name]",
            value: @user.first_name.to_s,
            placeholder: "Enter first name",
            autocomplete: "given-name",
            required: true
          )
          FormFieldError { @user.errors[:first_name].first }
        end

        FormField do
          FormFieldLabel(for: "user_last_name", required: true) { "Last Name" }
          Input(
            id: "user_last_name",
            type: :text,
            name: "user[last_name]",
            value: @user.last_name.to_s,
            placeholder: "Enter last name",
            autocomplete: "family-name",
            required: true
          )
          FormFieldError { @user.errors[:last_name].first }
        end
      end

      render Views::Shared::PhoneField.new(record: @user, parent_param: "user")

      avatar_field

      render Views::Shared::AddressSection.new(addressable: @user, parent_param: "user")

      Button(type: :submit, variant: :primary, class: "w-full") { "Update Profile" }
    end
  end

  private

  def saved_avatar?
    @user.avatar.attached? && @user.avatar.blob.persisted?
  end

  def avatar_field
    FormField do
      FormFieldLabel(for: "user_avatar", class: "cursor-pointer") { "Profile Picture" }

      if saved_avatar?
        div(class: "mb-2 text-sm text-muted-foreground") do
          a(
            href: rails_blob_path(@user.avatar, disposition: :inline),
            target: "_blank",
            class: "underline hover:text-foreground"
          ) { @user.avatar.filename.to_s }
          span(class: "ml-2 text-xs") { "(replace below)" }
        end
      end

      Input(
        id: "user_avatar",
        type: :file,
        name: "user[avatar]",
        accept: "image/*"
      )

      if saved_avatar?
        label(for: "remove_avatar", class: "mt-2 flex items-center gap-2 text-sm text-muted-foreground cursor-pointer") do
          input(type: :checkbox, id: "remove_avatar", name: "remove_avatar", value: "1",
                class: "size-4 rounded border-input accent-primary")
          plain "Remove photo"
        end
      end

      FormFieldError { @user.errors[:avatar].first }
    end
  end
end
