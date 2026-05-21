class AddDueDateToPaymentTerms < ActiveRecord::Migration[8.1]
  def change
    add_column :payment_terms, :due_date, :date
  end
end
