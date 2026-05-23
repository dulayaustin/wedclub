class MoveTimeZoneFromEventsToAccounts < ActiveRecord::Migration[8.1]
  def up
    add_column :accounts, :time_zone, :string, null: false, default: "Asia/Manila"

    Account.reset_column_information
    Event.reset_column_information

    if column_exists?(:events, :time_zone)
      execute(<<~SQL)
        UPDATE accounts
        SET time_zone = sub.time_zone
        FROM (
          SELECT DISTINCT ON (account_id) account_id, time_zone
          FROM events
          WHERE time_zone IS NOT NULL AND time_zone <> 'Asia/Manila'
          ORDER BY account_id, created_at ASC
        ) AS sub
        WHERE accounts.id = sub.account_id
      SQL
    end

    remove_column :events, :time_zone
  end

  def down
    add_column :events, :time_zone, :string, null: false, default: "Asia/Manila"

    Account.reset_column_information
    Event.reset_column_information

    execute(<<~SQL)
      UPDATE events
      SET time_zone = accounts.time_zone
      FROM accounts
      WHERE events.account_id = accounts.id
    SQL

    remove_column :accounts, :time_zone
  end
end
