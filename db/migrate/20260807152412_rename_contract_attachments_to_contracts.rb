class RenameContractAttachmentsToContracts < ActiveRecord::Migration[8.1]
  # The `contract` attachment became `has_many_attached :contracts`. Existing
  # Active Storage rows are stored under name = 'contract'; rename them so the
  # new plural association can find them (otherwise they'd be orphaned).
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
