class ChangePaymentMethodToEnumOnPayments < ActiveRecord::Migration[8.1]
  def change
    remove_column :payments, :payment_method, :string
    add_column    :payments, :payment_method, :integer
  end
end
