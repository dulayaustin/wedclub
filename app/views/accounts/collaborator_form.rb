# frozen_string_literal: true

class Views::Accounts::CollaboratorForm < Views::Base
  ACCESS_LEVEL_LABELS = { "full" => "Full access", "limited" => "Limited access" }.freeze

  def self.dom_id = "collaborator-add-form"

  def self.frame_id = "#{dom_id}-frame"

  def initialize(account:, invite: AccountCollaboratorInvite.new, form_id: nil)
    @account = account
    @invite  = invite
    @form_id = form_id
  end

  def view_template
    form_attrs = {
      action: account_collaborators_path(@account),
      method: :post,
      class: "space-y-4",
      data: {
        controller: "turbo-sheet access-level-preset",
        action: "turbo:submit-end->turbo-sheet#closeOnSuccess",
        access_level_preset_defaults_value: role_access_level_defaults.to_json
      }
    }
    form_attrs[:id] = @form_id if @form_id

    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")

      FormField do
        FormFieldLabel(for: "collaborator_email", required: true) { "Email" }
        Input(
          id: "collaborator_email",
          type: :email,
          name: "account_collaborator_invite[email]",
          value: @invite.email.to_s,
          placeholder: "name@example.com",
          required: true
        )
        FormFieldError { @invite.errors[:email].first }
      end

      FormField do
        FormFieldLabel { "Role" }
        Select do
          SelectInput(
            name: "account_collaborator_invite[role]",
            value: selected_role,
            id: "collaborator_role",
            data: { access_level_preset_target: "role", action: "change->access-level-preset#applyRoleDefault" }
          )
          SelectTrigger do
            SelectValue(placeholder: "Select a role", id: "collaborator_role") { selected_role.humanize }
          end
          SelectContent(outlet_id: "collaborator_role") do
            SelectGroup do
              AccountCollaboratorInvite.roles_for(@account).each do |role|
                SelectItem(value: role) { role.humanize }
              end
            end
          end
        end
        FormFieldError { @invite.errors[:role].first }
      end

      FormField do
        FormFieldLabel { "Access" }
        Select(data: { access_level_preset_target: "accessSelect" }) do
          SelectInput(name: "account_collaborator_invite[access_level]", value: selected_access_level, id: "collaborator_access_level")
          SelectTrigger do
            SelectValue(placeholder: "Select access", id: "collaborator_access_level") { ACCESS_LEVEL_LABELS.fetch(selected_access_level) }
          end
          SelectContent(outlet_id: "collaborator_access_level") do
            SelectGroup do
              ACCESS_LEVEL_LABELS.each do |access_level, label|
                SelectItem(value: access_level) { label }
              end
            end
          end
        end
        FormFieldHint { "Limited access hides the budget, costs and payments, and makes suppliers, venues and guests read-only." }
        FormFieldError { @invite.errors[:access_level].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { "Send Invite" }
    end
  end

  private

  def selected_role
    @invite.role.presence || "coordinator"
  end

  def selected_access_level
    @invite.access_level.presence || AccountCollaboratorInvite.default_access_level_for(selected_role)
  end

  def role_access_level_defaults
    AccountCollaboratorInvite.roles.keys.index_with { |role| AccountCollaboratorInvite.default_access_level_for(role) }
  end
end
