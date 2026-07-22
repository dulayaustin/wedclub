# frozen_string_literal: true

class Views::Accounts::ShowContent < Views::Base
  def initialize(account:, current_user:)
    @account = account
    @current_user = current_user
  end

  def view_template
    div(id: "account-show-content-#{@account.id}") do
      div(class: "mb-6 flex items-start justify-between gap-3") do
        div(class: "flex flex-wrap items-center gap-3") do
          Heading(level: 1) { @account.name }
          Badge(variant: :outline) { "Selected" } if current_account&.id == @account.id
          Badge(variant: :success) { "Owner" } if viewer_is_owner?
        end

        edit_sheet if viewer_is_owner?
      end

      div(class: "space-y-6") do
        Card do
          CardHeader do
            CardTitle { "Account Details" }
          end
          CardContent do
            div(class: "grid grid-cols-1 sm:grid-cols-2 gap-x-4 gap-y-5") do
              detail_item("Currency", icon: "banknotes") { currency_label }
              detail_item("Timezone", icon: "globe-alt") { @account.time_zone }
              # detail_item("Events", icon: "calendar-days") { "#{events_count} #{'event'.pluralize(events_count)}" }
              detail_item("Created", icon: "clock") { format_event_date(@account.created_at, zone: @account.time_zone) }
            end
          end
        end

        render Views::Accounts::MembersList.new(account: @account, current_user: @current_user)
      end
    end
  end

  private

  def viewer_is_owner?
    return @viewer_is_owner unless @viewer_is_owner.nil?
    @viewer_is_owner = @account.owned_by?(@current_user)
  end

  def events_count
    @events_count ||= @account.events.size
  end

  def currency_label
    "#{@account.currency} — #{currency_symbol_for(@account.currency)}"
  end

  def edit_sheet
    Sheet do
      SheetTrigger do
        Button(class: "gap-1.5") do
          heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
          plain "Edit"
        end
      end
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader do
          SheetTitle { "Edit Account" }
        end
        SheetMiddle do
          render Views::Accounts::Form.new(
            account:    @account,
            sheet_mode: true,
            form_id:    "account-edit-form-#{@account.id}"
          )
        end
      end
    end
  end
end
