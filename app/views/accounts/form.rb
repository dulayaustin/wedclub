# frozen_string_literal: true

class Views::Accounts::Form < Views::Base
  def initialize(account:, sheet_mode: false, form_id: nil)
    @account = account
    @sheet_mode = sheet_mode
    @form_id = form_id
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @account.persisted?

      FormField do
        FormFieldLabel(for: "account_name", required: true) { "Name" }
        Input(
          id: "account_name",
          type: :text,
          name: "account[name]",
          value: @account.name.to_s,
          placeholder: "Enter account name",
          required: true
        )
        FormFieldError { @account.errors[:name].first }
      end

      FormField do
        FormFieldLabel { "Currency" }
        Select do
          SelectInput(name: "account[currency]", value: selected_currency, id: "account_currency")
          SelectTrigger do
            SelectValue(placeholder: "Select a currency", id: "account_currency") { currency_label(selected_currency) }
          end
          SelectContent(outlet_id: "account_currency") do
            SelectGroup do
              CurrencyFormatting::SUPPORTED_CURRENCIES.each_key do |code|
                SelectItem(value: code) { currency_label(code) }
              end
            end
          end
        end
        FormFieldError { @account.errors[:currency].first }
      end

      FormField do
        FormFieldLabel { "Timezone" }
        Select do
          SelectInput(name: "account[time_zone]", value: selected_time_zone, id: "account_time_zone")
          SelectTrigger do
            SelectValue(placeholder: "Select a timezone", id: "account_time_zone") { time_zone_label(selected_time_zone) }
          end
          SelectContent(outlet_id: "account_time_zone") do
            SelectGroup do
              time_zone_options.each do |iana_name|
                SelectItem(value: iana_name) { time_zone_label(iana_name) }
              end
            end
          end
        end
        FormFieldError { @account.errors[:time_zone].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def form_url     = @account.persisted? ? account_path(@account) : accounts_path
  def submit_label = @account.persisted? ? "Update Account" : "Create Account"

  def selected_currency
    @account.currency.presence || CurrencyFormatting::DEFAULT_CURRENCY
  end

  def currency_label(code)
    "#{code} — #{CurrencyFormatting::SUPPORTED_CURRENCIES.dig(code, :symbol)}"
  end

  def selected_time_zone
    @account.time_zone.presence || "Asia/Manila"
  end

  def time_zone_options
    (ActiveSupport::TimeZone.all.map { |tz| tz.tzinfo.name } + [ "Asia/Manila" ]).uniq.sort
  end

  def time_zone_label(iana_name)
    tz = ActiveSupport::TimeZone[iana_name]
    return iana_name if tz.nil?
    offset = tz.formatted_offset
    "#{iana_name} (UTC#{offset})"
  end
end
