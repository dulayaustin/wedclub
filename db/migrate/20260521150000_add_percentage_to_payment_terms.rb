class AddPercentageToPaymentTerms < ActiveRecord::Migration[8.1]
  def up
    add_column :payment_terms, :percentage, :integer

    PaymentTerm.reset_column_information
    PaymentTerm.where(amount_type: PaymentTerm.amount_types[:percentage]).find_each do |pt|
      pct = pt.amount_value.to_i
      total = pt.payable&.payment_terms_total || 0
      new_amount = ((pct / 100.0) * total).round(2)
      pt.update_columns(percentage: pct, amount_value: new_amount)
    end
  end

  def down
    remove_column :payment_terms, :percentage
  end
end
