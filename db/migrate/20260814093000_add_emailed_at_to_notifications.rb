class AddEmailedAtToNotifications < ActiveRecord::Migration[8.1]
  def up
    add_column :notifications, :emailed_at, :datetime
    add_index :notifications, :account_id, where: "emailed_at IS NULL",
              name: "index_notifications_on_account_id_pending_email"

    execute "UPDATE notifications SET emailed_at = created_at"
  end

  def down
    remove_index :notifications, name: "index_notifications_on_account_id_pending_email"
    remove_column :notifications, :emailed_at
  end
end
