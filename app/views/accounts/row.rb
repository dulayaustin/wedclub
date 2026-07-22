# frozen_string_literal: true

class Views::Accounts::Row < Views::Base
  def initialize(account:, current_account:)
    @account = account
    @current_account = current_account
  end

  def view_template
    active = @current_account&.id == @account.id
    TableRow(id: "account-row-#{@account.id}", class: active ? "bg-muted/50" : nil) do
      TableCell(class: "align-top md:align-middle") do
        div(class: "flex flex-wrap items-center gap-2") do
          plain @account.name
          Badge(variant: :outline) { "Selected" } if active
          Badge(variant: :secondary) { "Owner" } if @account.owned_by?(current_user)
        end

        div(class: "md:hidden mt-1 text-xs text-muted-foreground") { created_label }
      end
      TableCell(class: "hidden md:table-cell") { created_label }
      TableCell(class: "text-right align-top md:align-middle") do
        div(class: "flex items-center justify-end gap-1 md:flex-nowrap md:gap-2") do
          Form(action: account_session_path, method: :post) do
            input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
            input(type: :hidden, name: "account_id", value: @account.id)
            Button(type: :submit, variant: :outline, size: :sm) { "Select" }
          end

          Tooltip do
            TooltipTrigger do
              Link(href: account_path(@account), variant: :ghost, size: :sm, icon: true, aria: { label: "View" }) do
                heroicon "eye", variant: :outline, options: { class: "size-4" }
              end
            end
            TooltipContent { "View" }
          end

          if @account.owned_by?(current_user)
            Sheet do
              SheetTrigger do
                Tooltip do
                  TooltipTrigger do
                    Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Edit" }) do
                      heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
                    end
                  end
                  TooltipContent { "Edit" }
                end
              end
              SheetContent(side: :right, class: "sm:max-w-lg") do
                SheetHeader do
                  SheetTitle { "Edit Account" }
                end
                SheetMiddle do
                  render Views::Accounts::Form.new(
                    account: @account,
                    sheet_mode: true,
                    form_id: "account-edit-form-#{@account.id}"
                  )
                end
              end
            end
          end
        end
      end
    end
  end

  private

  def created_label
    @account.created_at.strftime("%b %d, %Y")
  end
end
