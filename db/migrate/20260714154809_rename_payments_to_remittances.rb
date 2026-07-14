class RenamePaymentsToRemittances < ActiveRecord::Migration[8.1]
  def up
    rename_table :payments, :remittances
    rename_index :remittances, "index_payments_on_payable", "index_remittances_on_payable"
    rename_index :remittances, "index_payments_on_payable_and_paid_at", "index_remittances_on_payable_and_paid_at"
    execute("UPDATE active_storage_attachments SET record_type = 'Remittance' WHERE record_type = 'Payment'")
  end

  def down
    execute("UPDATE active_storage_attachments SET record_type = 'Payment' WHERE record_type = 'Remittance'")
    rename_index :remittances, "index_remittances_on_payable_and_paid_at", "index_payments_on_payable_and_paid_at"
    rename_index :remittances, "index_remittances_on_payable", "index_payments_on_payable"
    rename_table :remittances, :payments
  end
end
