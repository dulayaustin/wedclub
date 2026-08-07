class RenameContractAttachmentsToContracts < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE active_storage_attachments SET name = 'contracts'
      WHERE name = 'contract' AND record_type IN ('EventVenue', 'EventSupplier')
    SQL
  end

  def down
    execute <<~SQL
      UPDATE active_storage_attachments SET name = 'contract'
      WHERE name = 'contracts' AND record_type IN ('EventVenue', 'EventSupplier')
    SQL
  end
end
