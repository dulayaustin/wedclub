class AddCurrencyToAccounts < ActiveRecord::Migration[8.1]
  def change
    add_column :accounts, :currency, :string, null: false, default: "PHP"
  end
end
