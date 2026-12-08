# frozen_string_literal: true

class Views::Users::DeletionForm < Views::Base
  def self.dom_id = "profile-deletion-form"

  def self.frame_id = "#{dom_id}-frame"

  def initialize(owned_accounts:, shared_accounts:, errors: {}, form_id: nil)
    @owned_accounts  = owned_accounts
    @shared_accounts = shared_accounts
    @errors          = errors
    @form_id         = form_id
  end

  def view_template
    div(id: @form_id, class: "space-y-6") do
      render_consequences
      if @shared_accounts.any?
        render_transfer_required
      else
        render_form
      end
    end
  end

  private

  def render_consequences
    div(class: "space-y-3 text-sm text-muted-foreground") do
      p { "Deleting your account is permanent and cannot be undone. We will:" }
      ul(class: "list-disc space-y-1 pl-5") do
        li { "Delete your login, profile details and profile photo." }
        li { "Remove you from accounts you joined as a collaborator." }
        if @owned_accounts.any?
          li do
            plain "Delete the accounts you own, with all their events, guests, budgets, contracts and files: "
            strong(class: "text-foreground") { @owned_accounts.map(&:name).to_sentence }
            plain "."
          end
        end
      end
      p do
        plain "Copies in encrypted backups are overwritten within ninety (90) days. See our "
        a(href: privacy_path, target: "_blank", class: "underline underline-offset-4 hover:text-foreground") { "Privacy Policy" }
        plain "."
      end
    end
  end

  def render_transfer_required
    Alert(variant: :destructive) do
      heroicon "exclamation-triangle", variant: :outline, options: { class: "size-4" }
      AlertTitle { "Transfer ownership first" }
      AlertDescription do
        plain "Other people still use "
        strong { @shared_accounts.map(&:name).to_sentence }
        plain ". Make another member the owner from Settings › Members, then come back to delete your account."
      end
    end
  end

  def render_form
    Form(
      action: profile_deletion_path,
      method: :post,
      class: "space-y-4",
      data: { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" }
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")

      render Views::Shared::PasswordField.new(
        id: "profile_deletion_password",
        name: "profile_deletion[password]",
        label: "Current password",
        error: @errors[:password],
        autocomplete: "current-password"
      )

      FormField do
        FormFieldLabel(for: "profile_deletion_confirmation", required: true, class: "block") do
          plain "Type "
          code(class: "font-mono font-semibold") { Users::Destroy::CONFIRMATION_PHRASE }
          plain " to confirm"
        end
        Input(
          id: "profile_deletion_confirmation",
          type: :text,
          name: "profile_deletion[confirmation]",
          autocomplete: "off",
          pattern: Users::Destroy::CONFIRMATION_PHRASE,
          required: true
        )
        FormFieldError { @errors[:confirmation] }
      end

      Button(type: :submit, variant: :destructive, class: "w-full") { "Permanently delete my account" }
    end
  end
end
