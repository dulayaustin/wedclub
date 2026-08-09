# frozen_string_literal: true

class Views::Settings::AccountPanel < Views::Base
  def self.dom_id = "account-details"

  def initialize(account:, current_user:)
    @account = account
    @current_user = current_user
  end

  def view_template
    div(id: self.class.dom_id, class: "space-y-6") do
      div(class: "flex items-start justify-between gap-3") do
        div do
          Heading(level: 2) { "Account Details" }
          Text(size: "2", weight: "muted") { "Name, currency and timezone for this account" }
        end
        edit_sheet if viewer_is_owner?
      end

      Card do
        CardContent(class: "pt-6") do
          div(class: "grid grid-cols-1 gap-x-4 gap-y-5 sm:grid-cols-2") do
            detail_item("Name", icon: "identification") { @account.name }
            detail_item("Currency", icon: "banknotes") { currency_label }
            detail_item("Timezone", icon: "globe-alt") { @account.time_zone }
            detail_item("Created", icon: "clock") { format_event_date(@account.created_at, zone: @account.time_zone) }
          end
        end
      end

      unless viewer_is_owner?
        Text(size: "2", weight: "muted") { "Only the account owner can change these." }
      end
    end
  end

  private

  def viewer_is_owner?
    return @viewer_is_owner unless @viewer_is_owner.nil?
    @viewer_is_owner = @account.owned_by?(@current_user)
  end

  def currency_label
    "#{@account.currency} — #{currency_symbol_for(@account.currency)}"
  end

  def edit_sheet
    Sheet do
      SheetTrigger do
        Button(class: "gap-1.5 shrink-0") do
          heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
          plain "Edit"
        end
      end
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader do
          SheetTitle { "Edit Account" }
        end
        SheetMiddle do
          render Views::Accounts::Form.new(account: @account, form_id: Views::Accounts::Form.dom_id)
        end
      end
    end
  end
end
